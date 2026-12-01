# Resend reads its API key when it sends a message, so boot, asset precompilation, and bin/production-smoke
# need none. Without RESEND_API_KEY, the first message raises a KeyError naming it.
Resend.api_key = -> { ENV.fetch("RESEND_API_KEY") }
