# Facebook's requests and its profile, as developers.facebook.com gives them.
require "spinel-oauth-facebook"
require "spinel-oauth/testing"
require_relative "support/check"

NOW = 1_800_000_000
BACK = "https://app.example/auth/facebook/callback"

def sign_in(transport, body)
  transport.queue_answer(200, "{\"access_token\":\"tok\",\"token_type\":\"bearer\",\"expires_in\":5183944}")
  transport.queue_answer(200, body)
  client = SpinelOauth::Client.new(SpinelOauth::FacebookProvider.new("cid", "sec"), transport)
  attempt = client.start_attempt("", NOW)
  client.finish(attempt, "", BACK, SpinelOauth::CallbackQuery.new("c", attempt.attempt_state, ""), NOW)
end

SpinelOauthTest.test "the authorize URL has a state and no PKCE challenge" do
  client = SpinelOauth::Client.new(SpinelOauth::FacebookProvider.new("cid", "sec"), SpinelOauth::FakeTransport.new)
  assert_equal("", client.start_attempt("", NOW).attempt_verifier)
  assert_equal(
    "https://www.facebook.com/v25.0/dialog/oauth?response_type=code&client_id=cid" \
    "&redirect_uri=https%3A%2F%2Fapp.example%2Fauth%2Ffacebook%2Fcallback&scope=public_profile%2Cemail&state=st",
    client.authorize_url_for(SpinelOauth::Attempt.new("facebook", "st", "", "", NOW), BACK)
  )
end

SpinelOauthTest.test "the token request is a GET with the secret in its query" do
  transport = SpinelOauth::FakeTransport.new
  sign_in(transport, "{\"id\":\"1\"}")
  token = transport.fake_requests[0]
  assert_equal("GET", token.request_verb)
  assert_equal(
    "https://graph.facebook.com/v25.0/oauth/access_token?client_id=cid" \
    "&redirect_uri=https%3A%2F%2Fapp.example%2Fauth%2Ffacebook%2Fcallback&client_secret=sec&code=c",
    token.request_url
  )
  assert_equal("", token.request_form_body)
end

SpinelOauthTest.test "the profile request is signed with the app secret" do
  request = SpinelOauth::FacebookProvider.new("cid", "sec", "v26.0").signed_profile_request("tok", NOW)
  proof = SpinelOauth::Secure.hmac_sha256_hex("sec", "tok|1800000000")
  assert_equal(
    "https://graph.facebook.com/v26.0/me?fields=id%2Cname%2Cemail%2Cpicture&appsecret_proof=#{proof}&appsecret_time=1800000000",
    request.request_url
  )
  assert_equal("Bearer tok", request.request_header_map["Authorization"].to_s)
end

SpinelOauthTest.test "a profile's address is never taken as verified, and may be missing" do
  full = sign_in(SpinelOauth::FakeTransport.new,
                 "{\"id\":\"10158\",\"name\":\"Ann\",\"email\":\"ann\\u0040example.com\"," \
                 "\"picture\":{\"data\":{\"url\":\"https://cdn.example/p.jpg\",\"is_silhouette\":false}}}").grant_profile
  assert_equal("10158", full.profile_uid)
  assert_equal("ann@example.com", full.profile_email)
  refute(full.profile_email_verified?)
  assert_equal("https://cdn.example/p.jpg", full.profile_image_url)
  bare = sign_in(SpinelOauth::FakeTransport.new, "{\"id\":\"1\",\"name\":\"N\"}").grant_profile
  assert_equal("", bare.profile_email)
  assert_equal("", bare.profile_image_url)
end

SpinelOauthTest.summary
