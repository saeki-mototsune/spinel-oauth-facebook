# spinel-oauth-facebook

Sign-in with Facebook for [Spinel](https://github.com/matz/spinel) and
[CyberTrain](https://github.com/saeki-mototsune/CyberTrain): a provider for
[spinel-oauth](https://github.com/saeki-mototsune/spinel-oauth).

In a CyberTrain application, `cybertrain generate oauth facebook`
([how](https://github.com/saeki-mototsune/spinel-oauth#in-a-cybertrain-application))
adds this package and everything around it. Without CyberTrain:

```toml
[dependencies]
spinel-oauth = { git = "https://github.com/saeki-mototsune/spinel-oauth", ref = "v0.1.0" }
spinel-oauth-facebook = { git = "https://github.com/saeki-mototsune/spinel-oauth-facebook", ref = "v0.1.0" }
```

```ruby
require "spinel-oauth-facebook"

provider = SpinelOauth::FacebookProvider.new(client_id, client_secret)
```

## Setting up Facebook

In the app's settings at [developers.facebook.com](https://developers.facebook.com/apps):

- The client id is the App ID, the client secret the App Secret.
- Facebook Login, Valid OAuth Redirect URIs:
  `https://app.example.com/auth/facebook/callback`.
- A data deletion callback URL or instructions URL, which Facebook wants before
  the app goes live.

The provider asks for `public_profile,email`, which need no app review.

The Graph API version is v25.0 unless a third argument names another:
`FacebookProvider.new(client_id, client_secret, "v26.0")`.

## What it gives

Facebook does not document whether an address is confirmed, so the profile says
it is not verified, and a CyberTrain application mails a code to it before
making a user. A person without a valid address, or who declined to share it,
gives none. The account's id is the person's for this app alone.

Facebook takes the app secret in the query of the token request: a transport
must not log the URLs it sends to. Requests carry `appsecret_proof`, so
**Require App Secret** can be on.

## Development

`script/test` runs the tests against a checkout of spinel-oauth beside this
one, under Ruby and under Spinel.

## License

MIT, see [LICENSE](LICENSE).
