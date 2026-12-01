class ApplicationMailer < ActionMailer::Base
  # Every message comes from MAIL_FROM, a sender at a domain Resend has verified; see DEPLOY.md. Until it is set,
  # mail comes from Resend's test sender, which delivers only to the address that owns the Resend account.
  default from: -> { ENV.fetch("MAIL_FROM") { email_address_with_name("onboarding@resend.dev", t("app_name")) } }
  layout "mailer"
end
