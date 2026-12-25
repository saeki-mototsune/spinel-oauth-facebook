# spinel-oauth-facebook: sign-in with Facebook, a provider for
# spinel-oauth.
require "spinel-oauth"

module SpinelOauth
  # https://developers.facebook.com/documentation/facebook-login/guides/advanced/manual-flow
  # The code is changed for a token by a GET whose query holds the app
  # secret, so the URL must reach no log. Facebook documents PKCE for its
  # OIDC flow only; this one is guarded by the state and the secret.
  class FacebookProvider < Provider
    # The Graph API version asked for unless another is given.
    GRAPH_VERSION = "v25.0"

    def initialize(client_id, client_secret, graph_version = GRAPH_VERSION)
      super(client_id, client_secret)
      @graph_version = graph_version
    end

    # @return [String]
    def provider_name = "facebook"

    # @return [String]
    def provider_label = "Facebook"

    # @return [String]
    def authorize_endpoint = "https://www.facebook.com/#{@graph_version}/dialog/oauth"

    # @return [String]
    def token_endpoint = "https://graph.facebook.com/#{@graph_version}/oauth/access_token"

    # @return [String]
    def profile_endpoint = "https://graph.facebook.com/#{@graph_version}/me"

    # @return [String]
    def scope_text = "public_profile,email"

    # @return [Boolean]
    def uses_pkce? = false

    # @return [HttpRequest]
    def token_request(code, redirect_uri, verifier)
      query = Secure.form_text([["client_id", client_id], ["redirect_uri", redirect_uri],
                                ["client_secret", client_secret], ["code", code]])
      # Bound first: spinel-oauth's NOTES.md rule 58.
      url = "#{token_endpoint}?#{query}"
      HttpRequest.new("GET", url, "", { "Accept" => "application/json" })
    end

    # The token goes in the Authorization header; appsecret_proof (with its
    # time, five minutes valid) shows the request comes from the app's
    # server, for apps that turn "Require App Secret" on.
    # https://developers.facebook.com/documentation/facebook-login/security
    # @return [HttpRequest]
    def profile_request(token)
      signed_profile_request(token.field_text("access_token"), Time.now.to_i)
    end

    # @return [HttpRequest]
    def signed_profile_request(access_token, now)
      proof = Secure.hmac_sha256_hex(client_secret, "#{access_token}|#{now}")
      query = Secure.form_text([["fields", "id,name,email,picture"], ["appsecret_proof", proof],
                                ["appsecret_time", now.to_s]])
      url = "#{profile_endpoint}?#{query}"
      headers = { "Authorization" => "Bearer #{access_token}" }
      HttpRequest.new("GET", url, "", headers)
    end

    # email is missing when the person has no valid one or declined it, and
    # Facebook does not say whether it is confirmed: it is given as not
    # verified. The id is the person's for this app alone.
    # @return [Profile]
    def read_profile(document)
      image = document.field_document("picture").field_document("data").field_text("url")
      uid = document.field_text("id")
      full_name = document.field_text("name")
      email = document.field_text("email")
      Profile.new(uid, full_name, email, false, image)
    end
  end
end
