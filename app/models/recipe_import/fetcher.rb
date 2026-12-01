require "net/http"
require "resolv"

# Fetches a recipe page for import, refusing anything but a public web page:
# - http or https only, on the default ports or any port the URL names;
# - every address the host resolves to must be public (no loopback, private, link-local, carrier-grade NAT,
#   multicast, or reserved ranges), and the connection goes to the checked address so a second lookup cannot
#   swap it (DNS rebinding);
# - at most MAX_REDIRECTS redirects, each checked the same way;
# - OPEN_TIMEOUT/READ_TIMEOUT seconds and at most MAX_BYTES of body.
class RecipeImport::Fetcher
  class Error < StandardError
    attr_reader :reason

    def initialize(reason)
      @reason = reason
      super(reason.to_s)
    end
  end

  MAX_REDIRECTS = 3
  MAX_BYTES = 2.megabytes
  OPEN_TIMEOUT = 5
  READ_TIMEOUT = 5

  BLOCKED_RANGES = %w[
    0.0.0.0/8 10.0.0.0/8 100.64.0.0/10 127.0.0.0/8 169.254.0.0/16 172.16.0.0/12 192.0.0.0/24 192.0.2.0/24
    192.168.0.0/16 198.18.0.0/15 198.51.100.0/24 203.0.113.0/24 224.0.0.0/4 240.0.0.0/4 255.255.255.255/32
    ::/128 ::1/128 64:ff9b::/96 100::/64 2001:db8::/32 fc00::/7 fe80::/10 ff00::/8
  ].map { |range| IPAddr.new(range) }.freeze

  Page = Data.define(:url, :body)

  def self.public_address?(address)
    ip = IPAddr.new(address)
    ip = ip.native if ip.ipv4_mapped? || ip.ipv4_compat?
    BLOCKED_RANGES.none? { |range| range.family == ip.family && range.include?(ip) }
  rescue IPAddr::InvalidAddressError
    false
  end

  # Returns a Page or raises Error with a reason: :invalid_url, :blocked_address, :unreachable, :too_many_redirects,
  # :too_large, or :http_error.
  def fetch(url)
    uri = parse(url)
    (MAX_REDIRECTS + 1).times do
      response, body = request(uri)
      case response
      when Net::HTTPRedirection
        location = response["location"].presence or raise Error.new(:http_error)
        uri = parse(uri.merge(location).to_s)
      when Net::HTTPSuccess
        return Page.new(url: uri.to_s, body:)
      else
        raise Error.new(:http_error)
      end
    end
    raise Error.new(:too_many_redirects)
  end

  private

  def parse(url)
    uri = URI.parse(url.to_s.strip)
    raise Error.new(:invalid_url) unless uri.is_a?(URI::HTTP) && uri.host.present? && uri.userinfo.nil?

    uri
  rescue URI::InvalidURIError
    raise Error.new(:invalid_url)
  end

  def resolve(host)
    addresses = Resolv.getaddresses(host.delete_prefix("[").delete_suffix("]"))
    raise Error.new(:unreachable) if addresses.empty?
    raise Error.new(:blocked_address) unless addresses.all? { |address| self.class.public_address?(address) }

    addresses.first
  end

  def request(uri)
    address = resolve(uri.host)
    http = Net::HTTP.new(uri.host, uri.port)
    http.ipaddr = address
    http.use_ssl = uri.scheme == "https"
    http.open_timeout = OPEN_TIMEOUT
    http.read_timeout = READ_TIMEOUT
    http.write_timeout = READ_TIMEOUT
    http.ssl_timeout = OPEN_TIMEOUT if http.use_ssl?
    http.start do
      get = Net::HTTP::Get.new(uri.request_uri, "Accept" => "text/html,application/xhtml+xml", "User-Agent" => "PantryLedgerRecipeImport/1.0")
      http.request(get) do |response|
        raise Error.new(:too_large) if response["content-length"].to_i > MAX_BYTES

        body = +""
        if response.is_a?(Net::HTTPSuccess)
          response.read_body do |chunk|
            body << chunk
            raise Error.new(:too_large) if body.bytesize > MAX_BYTES
          end
        end
        return [response, body.force_encoding(Encoding::UTF_8).scrub]
      end
    end
  rescue Error
    raise
  rescue Timeout::Error, SocketError, SystemCallError, OpenSSL::SSL::SSLError, IOError, Net::HTTPBadResponse
    raise Error.new(:unreachable)
  end
end
