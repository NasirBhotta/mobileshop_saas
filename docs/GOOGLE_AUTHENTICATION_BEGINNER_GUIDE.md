# Google Authentication from Scratch

**Flutter, Supabase, OAuth 2.0, OpenID Connect aur PKCE — Nizaaam application ke context mein.**

Is guide ko sequence mein parho. Pehle identity aur permissions ki foundation, phir OAuth protocol ke actual request/response steps, phir Google Cloud configuration aur Flutter code. Aakhir mein interview explanation aur troubleshooting reference hai.

## 1. Authentication, authorization aur session

Imagine karo ke Ali aur Bilal dono Nizaaam use karte hain. Ali ek shop ka owner hai aur Bilal doosri shop ka owner hai.

- **Authentication** identity verify karti hai. System ko pata chalta hai ke login karne wala Ali hai.
- **Authorization** verified user ki permissions decide karti hai. Ali apni shop ki sales dekh sakta hai. Cashier ki permissions owner se different ho sakti hain.
- **Session** login ke baad application aur server ke darmiyan authenticated relationship represent karta hai.

Traditional email/password login mein application ka auth server credentials verify karta hai. Google login mein user Google ke login page par authenticate hota hai. Hamari application Google ki verified identity ko accept karke apna session establish karti hai. Isse **federated authentication** kehte hain.

HTTP ka basic model stateless hai. User ek successful login ke baad sales ki request kare to API ko us request ki identity establish karni hoti hai. Iske liye session cookie ya access token use hota hai. Supabase client authenticated requests ke saath access token bhejta hai. Server token verify karke user identify karta hai aur data access checks apply karta hai.

## 2. OAuth 2.0 — foundation

OAuth 2.0 (Open Authorization) ek authorization framework hai. Ye application ko user ki permission se kisi doosri service ki protected API access karne ka mechanism deta hai.

Example — ek calendar application Google Calendar read karna chahti hai. User Google par consent deta hai aur Google application ko calendar read karne ki limited permission wala access token issue karta hai. Google user ka password apne login system mein handle karta hai.

OAuth mein chaar important roles hain.

| Role | Meaning | Google wale example mein |
|---|---|---|
| Resource Owner | Data ya account ka owner | Google account wala user |
| Client | Access request karne wali application | Supabase Auth, Google ke perspective se |
| Authorization Server | Permissions verify karke tokens issue karta hai | Google OAuth server |
| Resource Server | Protected information provide karta hai | Google UserInfo ya Calendar API |

Nizaaam ke architecture mein Flutter Supabase Auth ka client bhi hai. Supabase Google ke saath OAuth client ki responsibility perform karta hai aur Flutter ke liye application session issue karta hai. Isliye complete flow mein do auth systems participate karte hain.

[OAuth 2.0 specification (RFC 6749)](https://www.rfc-editor.org/info/rfc6749/).

## 3. OpenID Connect (OIDC) aur Google Sign-In

Login ke liye hamein pata hona chahiye ke Google account kis user ka hai. OpenID Connect, OAuth 2.0 ke upar authentication aur identity layer provide karta hai. Is protocol mein identity verify karne ke liye **ID Token** milta hai.

OAuth request mein permissions ko **scopes** kehte hain.

| Scope | Access |
|---|---|
| `openid` | OpenID Connect identity flow activate karta hai |
| `email` | Google account ki email information |
| `profile` | Basic profile information, jaise name aur picture |

Nizaaam ke Google login ke liye ye basic identity permissions kaafi hain. Gmail, Drive ya Calendar data access karne ke liye respective additional permissions chahiye hongi.

### ID Token ke andar kya hota hai?

ID Token aam tor par digitally signed JWT hota hai. Example **claims** ko samjho.

```json
{
  "iss": "https://accounts.google.com",
  "sub": "12345678901234567890",
  "aud": "example-client.apps.googleusercontent.com",
  "iat": 1760000000,
  "exp": 1760003600,
  "email": "ali@example.com",
  "email_verified": true,
  "name": "Ali"
}
```

| Claim | Meaning |
|---|---|
| `iss` (issuer) | Token issue karne wala trusted service |
| `sub` (subject) | Google account ka stable unique identifier |
| `aud` (audience) | Application jiske liye token issue hua |
| `iat` (issued at) | Token issue hone ka waqt |
| `exp` (expiration) | Token ki expiry |
| `email_verified` | Provider ne email verify ki hai ya nahi |
| `nonce` | Agar request mein diya ho, ID token ko original login request se bind karta hai |

Token accept karne ke liye signature, trusted issuer, correct audience, expiry aur applicable nonce validate kiye jate hain. Google account identify karne ke liye `sub` reliable identifier hai, kyun ke email change ho sakti hai.

Interview terminology mein Google Sign-In ko **OAuth 2.0 authorization-code flow with OpenID Connect** describe karna precise hai. [Google OpenID Connect documentation](https://developers.google.com/identity/openid-connect/openid-connect).

## 4. Client ID aur Client Secret

Google ko maloom hona chahiye ke OAuth request kis registered application ki taraf se aa rahi hai. Google Cloud mein OAuth application register karne par credentials milte hain.

| Credential | Responsibility | Kahan rakha jata hai |
|---|---|---|
| Client ID | Google ke saamne registered OAuth application ki identification | Public identifier, request mein ja sakta hai |
| Client Secret | Confidential client ki server-side authentication | Supabase Google provider configuration |
| User credentials | Individual Google user ki identity | Google ka login system |

Client ID ko application ka account number samjho. Client Secret us registered confidential application's credential hai. Ek hi OAuth client se bohat se different users login kar sakte hain. Individual users apni Google identity se authenticate hote hain.

### Public client aur confidential client

- **Public client** installed Flutter app, mobile app ya browser app. User compiled app inspect kar sakta hai, isliye shared secrets ko confidential rakhne ki guarantee available nahi hoti.
- **Confidential client** trusted backend server. Server apne OAuth credentials protected configuration mein rakh sakta hai.

Hamare case mein Flutter public client hai. Supabase Google ke saamne confidential client hai, isliye Google Client Secret Supabase ke provider settings mein jayega. Flutter ke environment variables ya compiled executable mein Google secret include karna usse users ke liye recoverable bana deta hai.

Google Cloud API key, Google OAuth Client ID, Supabase publishable/anon key, aur user session JWT different credentials hain. Google Client ID OAuth registration identify karta hai. Supabase publishable/anon key Data API ko project/client identify karne mein madad deti hai. User ki authenticated identity uske session JWT se aati hai.

[Google OAuth setup and credentials](https://developers.google.com/identity/protocols/oauth2/web-server), [Supabase API keys](https://supabase.com/docs/guides/getting-started/api-keys).

## 5. Redirect URI, callback aur deep link

OAuth login mein user application se browser mein Google par jata hai. Google login ke baad result kisi registered address par bhejta hai. Is address ko **redirect URI** kehte hain. Jo endpoint result receive aur process karta hai, woh **callback** endpoint hai.

Hamare project mein do redirects hain.

| Redirect | Destination | Configuration |
|---|---|---|
| Google → Supabase | `https://kwxqukkdrpiyjnxxccil.supabase.co/auth/v1/callback` | Google Cloud OAuth client's Authorized redirect URIs |
| Supabase → Windows app | `io.supabase.mobileshop://login-callback/` | Supabase Auth Redirect URLs aur Windows protocol registration |

Google registered callback address ko exact match karta hai. Scheme (`https`), domain, path aur relevant trailing slash sahi hone chahiye. Supabase bhi application ki callback URL ko allowlist ke against check karta hai.

`io.supabase.mobileshop://` ek custom URI scheme hai. Jab Windows browser is URI ko open karta hai, operating system registered handler ki madad se Nizaaam launch karta hai ya running instance tak link forward karta hai. Isi behavior ko deep linking kehte hain.

Web par application HTTP/HTTPS URL receive karti hai. Installed Android aur iOS apps bhi native callback register kar sakti hain. Nizaaam mein Windows protocol registration aur mobile URI scheme pehle se password recovery flow mein use hoti hain.

[Supabase redirect URLs](https://supabase.com/docs/guides/auth/redirect-urls), [Native deep linking](https://supabase.com/docs/guides/auth/native-mobile-deep-linking?platform=flutter).

## 6. Authorization code flow — button se login tak

Google aur Supabase do different token issuers hain aur dono ke authorization codes alag purposes ke liye use hote hain.

```mermaid
sequenceDiagram
    actor U as User
    participant F as Flutter SDK
    participant S as Supabase Auth
    participant G as Google Auth
    U->>F: Continue with Google
    F->>F: Generate PKCE verifier and challenge
    F->>S: Start Google OAuth with app redirect and challenge
    S->>G: Browser redirect with Google client ID, scope, state and callback
    G->>U: Login and consent when needed
    U->>G: Approve identity access
    G->>S: Redirect with Google authorization code and state
    S->>G: Server-side code exchange using OAuth client credentials
    G-->>S: Identity information and provider tokens
    S->>S: Resolve Supabase user identity
    S->>F: App deep link with Supabase authorization code
    F->>S: Exchange code using original PKCE verifier
    S-->>F: Supabase session access token and refresh token
    F->>F: Persist session and emit signedIn event
```

### 6.1 Browser login request

Jab Flutter `signInWithOAuth` call karta hai, SDK Supabase ka OAuth authorize URL prepare karta hai. Browser Supabase ki taraf jata hai, jo Google OAuth request prepare karke user ko Google par redirect karta hai.

Google request roughly is tarah ki hoti hai. Ye learning ke liye illustrative request hai. SDK aur Supabase actual URL encoding aur security parameters handle karte hain.

```http
GET https://accounts.google.com/o/oauth2/v2/auth
  ?client_id=EXAMPLE_CLIENT_ID
  &redirect_uri=https://PROJECT_REF.supabase.co/auth/v1/callback
  &response_type=code
  &scope=openid%20email%20profile
  &state=RANDOM_REQUEST_STATE
```

- `response_type=code` se server authorization code return karega.
- `scope` se Google requested permissions determine karta hai.
- `state` se OAuth transaction ko original request ke saath associate karne aur CSRF protection mein madad milti hai.

### 6.2 Consent aur Google callback

Google user ko sign-in aur permissions approve karne ka page dikhata hai. Agar user reject kare, OAuth process error ke saath terminate ho sakta hai. Agar approve kare, Google browser ko registered Supabase callback par redirect karta hai.

```text
https://PROJECT_REF.supabase.co/auth/v1/callback?code=GOOGLE_CODE&state=...
```

An **authorization code** temporary credential hai. Ye short-lived hota hai aur successful exchange ke baad reuse ke liye invalid ho jata hai. Supabase Auth is code ko Google ke token endpoint par server-side exchange karta hai.

```http
POST https://oauth2.googleapis.com/token
Content-Type: application/x-www-form-urlencoded

grant_type=authorization_code
&code=GOOGLE_CODE
&client_id=EXAMPLE_CLIENT_ID
&client_secret=SERVER_SECRET
&redirect_uri=https://PROJECT_REF.supabase.co/auth/v1/callback
```

Google response identity information, access token, aur configuration/consent ke mutabiq refresh token contain kar sakta hai. OIDC flow mein ID token bhi identity prove karne ke liye milta hai. Supabase provider response process karke user ki local Auth identity resolve karta hai.

### 6.3 Supabase callback aur app session

Supabase browser ko application ke registered deep link par apna PKCE auth code bhejta hai.

```text
io.supabase.mobileshop://login-callback/?code=SUPABASE_CODE
```

Flutter SDK callback receive karke original PKCE verifier ke saath code exchange karta hai. Supabase Auth successful exchange par apna session issue karta hai. Supabase PKCE code ki validity five minutes hai aur ek successful exchange allowed hota hai.

Is process mein Google password Google ke login page mein enter hota hai. Google access token Google API access karne ke liye hai. Supabase access token application ki API aur database requests authorize karne ke liye hai.

[Google authorization code flow](https://developers.google.com/identity/protocols/oauth2/web-server?hl=en), [Supabase PKCE flow](https://supabase.com/docs/guides/auth/sessions/pkce-flow), [Supabase Google Sign-In](https://supabase.com/docs/guides/auth/social-sign-in/auth-google).

## 7. PKCE, state aur nonce ki detail

PKCE ka full form **Proof Key for Code Exchange** hai. Iska pronunciation aam tor par “pixie” hota hai.

Suppose koi doosri application Windows callback mein temporary authorization code intercept kar le. Authorization server ko verify karna hai ke code exchange karne wali application instance ke paas original login request ka proof hai.

PKCE is problem ko is sequence se solve karta hai.

1. Client har login attempt ke liye strong, random `code_verifier` generate karta hai.
2. Verifier se SHA-256 aur Base64URL use karke `code_challenge` create karta hai.
3. Authorization request mein challenge aur method `S256` bhejta hai. Verifier local side par preserve hota hai.
4. Callback se authorization code milta hai.
5. Client token endpoint ko code aur original verifier bhejta hai.
6. Server verifier se challenge dobara calculate karke original challenge se match karta hai. Mismatch hone par exchange reject hota hai.

```text
code_challenge = BASE64URL(SHA256(code_verifier))
```

Verifier randomly generated temporary secret hai. RFC 7636 ke mutabiq verifier 43–128 allowed URL-safe characters ka hota hai. Intercepted authorization code ko redeem karne ke liye corresponding verifier bhi required hai.

```mermaid
flowchart LR
    V[Random verifier stays with client] --> H[SHA-256 and Base64URL]
    H --> C[Challenge stored with auth request]
    C --> A[Authorization code issued]
    A --> E[Token exchange with code and verifier]
    V --> E
    E --> M{Recomputed challenge matches?}
    M -->|Yes| T[Issue session tokens]
    M -->|No| R[Reject the exchange]
```

### Teen security parameters ke purposes

| Parameter | Purpose |
|---|---|
| `state` | Callback ko correct initiating transaction se relate karna aur forged callback/CSRF se protection mein madad |
| `code_verifier` / `code_challenge` | Authorization code exchange ko initiating client se bind karna |
| `nonce` | OIDC ID token ko original authentication request se tie karna, replay protection mein madad |

Hamare installed `supabase_flutter` SDK mein PKCE default hai. SDK verifier storage, challenge, app callback parsing aur session exchange handle karta hai. Google-side OAuth state aur code exchange Supabase Auth handle karta hai.

[PKCE RFC 7636](https://www.rfc-editor.org/info/rfc7636/), [OAuth security best practices RFC 9700](https://www.rfc-editor.org/rfc/rfc9700.html).

## 8. Tokens ki complete vocabulary

OAuth ke interview mein access token, refresh token, ID token aur authorization code ko identify karna zaroori hota hai.

| Value | Issuer | Meaning | Kahan use hota hai |
|---|---|---|---|
| Google auth code | Google | Temporary code | Supabase se Google token exchange |
| Google ID token | Google | Verified Google identity assertion | Provider identity validation |
| Google access token | Google | Granted Google API access | Google UserInfo ya permitted Google APIs |
| Google refresh token | Google, jab applicable ho | Google API access renew karna | Authorized provider API integration |
| Supabase auth code | Supabase | Temporary app login completion code | Flutter PKCE exchange |
| Supabase access token | Supabase | App request ki authenticated identity | Supabase Data API / Storage / protected APIs |
| Supabase refresh token | Supabase | App session renew karna | Supabase Auth refresh endpoint |

**Bearer token** aisa credential hai jiske possession se API access mil sakta hai, subject to expiry, signature, scopes aur server policies. Access aur refresh token ko sensitive credential ki tarah handle karo. Logs, screenshots aur public repositories se tokens aur secrets ko exclude karo.

## 9. JWT (JSON Web Token)

JWT ek compact token format hai. Supabase ke signed access token mein teen encoded parts hotay hain.

```text
header.payload.signature
```

- **Header** token type, signing algorithm aur zaroorat par signing key ID batata hai.
- **Payload** claims carry karta hai, jaise `sub`, `iss`, `aud`, `exp`, `role` aur `session_id`.
- **Signature** header aur payload ki authenticity verify karne ke liye hai.

Base64URL encoding reversible hai. Normal signed JWT ka payload decode karke parhna possible hai. Agar koi payload mein role ya user ID edit kare to signature verification fail hogi. Server complete JWT validation ke baad claims trust karta hai. Access token format JWT ho sakta hai, jabke refresh token ek opaque string bhi ho sakta hai.

Supabase Auth ka JWT roughly aisa nazar aa sakta hai. Ye sample claims hain.

```json
{
  "sub": "2cfe9af8-8f12-40b1-8a1e-766cff6b0001",
  "iss": "https://PROJECT_REF.supabase.co/auth/v1",
  "aud": "authenticated",
  "role": "authenticated",
  "exp": 1760003600,
  "session_id": "86450f6d-9f8f-4b2a-8d05-46be31340001"
}
```

`sub` yahan Supabase Auth user ka UUID hai. `role: authenticated` Postgres access role ko indicate karta hai. Nizaaam ka owner, manager ya cashier business role application profile aur permission tables se resolve hota hai. JWKS (JSON Web Key Set) public signing keys publish karta hai jab issuer asymmetric signing keys use karta hai. Verification ke liye trusted JWT library ya Supabase ke supported methods use karo.

[Supabase JWT guide](https://supabase.com/docs/guides/auth/jwts), [JWT claim reference](https://supabase.com/docs/guides/auth/jwt-fields).

## 10. Access token expire ho to kya hoga?

Short-lived access tokens exposure ka duration limit karte hain. Supabase Auth access token ke sath refresh token deta hai. Successful refresh se naya access token aur rotated refresh token milta hai.

```mermaid
sequenceDiagram
    participant F as Flutter
    participant S as Supabase Auth
    participant D as Data API
    F->>D: Request with access token
    D-->>F: Authorized response
    F->>S: Refresh token exchange before expiry
    S-->>F: New access token and refresh token
    F->>D: Request with new access token
```

Flutter mein `autoRefreshToken: true` hone ki wajah se SDK session refresh manage karta hai. Session invalid ya revoked ho jaye aur refresh fail kare to app user ko dobara login flow mein la sakti hai.

### Sign out

`supabase.auth.signOut()` application session end karta hai aur selected sign-out scope ke refresh sessions revoke karta hai. SDK local auth state clear karta hai. Already issued JWTs apni expiry tak technically valid reh sakte hain, isliye immediate revocation required ho to server-side active-account checks bhi important hote hain. Nizaaam ka router server se account state verify karta hai. Google browser account aur Supabase application session apni separate lifecycles rakhte hain.

[Supabase session lifecycle](https://supabase.com/docs/guides/auth/sessions).

## 11. Google user Nizaaam ke database user se kaise map hota hai?

Google account ID aur Supabase Auth UUID ko provider identity link connect karta hai. Supabase Auth ke built-in tables aur application data ka different purpose hai.

| Table | Responsibility |
|---|---|
| `auth.users` | Supabase authenticated user ka UUID aur identity-related information |
| `auth.identities` | Google, email jaise login methods ki associated identities |
| `auth.sessions` | User sessions ka server-side record |
| `public.users` | Nizaaam ka business profile, name, tenant, branch aur role |
| `public.tenants` | Shop/business record |
| `public.branches` | Shop ke branches |

```mermaid
erDiagram
    AUTH_USERS ||--o{ AUTH_IDENTITIES : has
    AUTH_USERS ||--o{ AUTH_SESSIONS : has
    AUTH_USERS ||--o| PUBLIC_USERS : identifies
    TENANTS o|--o{ PUBLIC_USERS : membership
    TENANTS ||--o{ BRANCHES : owns
    TENANTS ||--o{ PRODUCTS : contains
```

Google se first sign-in karne wale new user ka Supabase Auth account ban sakta hai, jab signups enabled hon. Nizaaam ka existing profile setup flow `public.users` record ensure karta hai. Tenant setup ke baad shop information link hoti hai. Existing profile ka tenant aur permissions stored profile se resolve hote hain.

Google identity aur existing user account ke email match par Supabase automatic identity linking support karta hai, subject to provider verification aur linking rules. Isse supported conditions mein existing user UUID retain hota hai aur multiple sign-in methods same user se associate ho sakte hain. Supabase linking aur email verification checks handle karta hai. Application user ka shop access uske existing profile se resolve karti hai.

[Supabase identity linking](https://supabase.com/docs/guides/auth/auth-identity-linking).

### Authorization end-to-end

Ali aur Bilal ka Google login successful ho gaya. Dono ke Supabase access tokens mein separate `sub` user IDs hain. Nizaaam ke `public.users` mein Ali ka `tenant_id = shop-a` aur Bilal ka `tenant_id = shop-b` hai.

Supabase client request ke saath user JWT send karta hai, conceptually `Authorization: Bearer <access_token>` header mein. Postgres RLS `auth.uid()` se current user identify karti hai aur stored membership ke mutabiq allowed rows determine karti hai. Nizaaam ki existing policies `current_user_tenant_id()` jaise helpers bhi use karti hain. Branch access aur action permissions further restrictions apply kar sakti hain.

Illustrative tenant read policy using the project's existing tenant lookup helper:

```sql
create policy "read tenant expenses"
on public.expenses
for select
to authenticated
using (tenant_id = public.current_user_tenant_id());
```

Ye teaching example hai. Nizaaam mein actual expense policies already defined hain. Production authorization mein SELECT, INSERT, UPDATE aur DELETE ki requirements individually review hoti hain. Database user ID, tenant aur role trusted source se derive karna direct API requests ko bhi protect karta hai. Client-side filters relevant records dikhate hain aur server-side checks access enforce karte hain.

Supabase publishable/anon key Flutter mein project access initialize karti hai. User JWT signed-in identity represent karta hai. Supabase secret/service-role keys privileged backend operations ke liye hain, kyun ke unse RLS bypass ho sakti hai. Authorization ke liye trusted profile records aur controlled privileges use karo. User-editable metadata display name jaise data ke liye theek hai.

[Supabase RLS](https://supabase.com/docs/guides/database/postgres/row-level-security), [Secure data access](https://supabase.com/docs/guides/database/secure-data).

## 12. Practical configuration — zero se Google Cloud tak

### Step 1. Google Cloud project create karo

1. [Google Cloud Console](https://console.cloud.google.com/projectcreate) open karo.
2. Project name `Nizaaam` use kar sakte ho.
3. Create karke project select karo.

Cloud project OAuth applications, permissions aur credentials ko manage karne ke liye Google ka container hai.

### Step 2. Consent screen configure karo

1. [Google Auth Platform](https://console.cloud.google.com/auth/overview) open karo.
2. Branding mein application name, support email aur contact email configure karo.
3. Audience mein `External` choose karo taake personal Gmail users participate kar saken.
4. Testing ke dauran applicable test-user configuration mein apna Google test account add karo.
5. Identity sign-in ke basic scopes `openid`, `email` aur `profile` samjho. Additional Google APIs ka access feature requirements ke mutabiq configure hota hai.

Consent screen Google user ko application ki identity aur requested permissions dikhata hai. Public production launch ke liye branding, publishing status, policy links aur scope-specific Google requirements check karo.

### Step 3. OAuth client create karo

1. Google Auth Platform ke `Clients` section mein `Create client` select karo.
2. Application type **Web application** choose karo, kyun ke current Windows implementation mein Supabase server Google code exchange handle karta hai.
3. Name `Nizaaam Supabase OAuth` rakho.
4. Authorized redirect URIs mein Supabase Google provider se milne wala callback URL enter karo. Current project ka URL ye hai.

```text
https://kwxqukkdrpiyjnxxccil.supabase.co/auth/v1/callback
```

5. Windows browser OAuth test mein JavaScript origins ki separate website entry required nahi hoti. Agar web app mein Google JavaScript integration use ho to configured web origin add karna hota hai.
6. Create karne par Client ID aur Client Secret milenge. Secret ko directly trusted provider configuration mein transfer karo.

### Step 4. Supabase Google provider enable karo

1. [Supabase Google provider settings](https://supabase.com/dashboard/project/kwxqukkdrpiyjnxxccil/auth/providers) open karo.
2. Google provider enable karo.
3. Google Client ID aur Client Secret enter karke save karo.
4. [Supabase URL Configuration](https://supabase.com/dashboard/project/kwxqukkdrpiyjnxxccil/auth/url-configuration) mein Additional Redirect URLs ke andar Windows callback add karo.

```text
io.supabase.mobileshop://login-callback/
```

Google callback aur app callback dono ki apni configuration jagah hai. Google Authorization server Supabase ko result bhejega, Supabase app ko result bhejega. Supabase ka Site URL also configure hota hai, jo applicable fallback redirect ke liye use hota hai.

[Google console setup for Supabase](https://supabase.com/docs/guides/auth/social-sign-in/auth-google).

## 13. Flutter implementation scratch se

Nizaaam mein `supabase_flutter` already installed hai. Existing browser OAuth approach Windows ke liye SDK ke `signInWithOAuth` method aur registered native URI ko use karti hai. Agar fresh Flutter project ho, dependency add karne ke liye terminal mein `flutter pub add supabase_flutter` run karo.

### Step 1. Supabase initialize karna

`lib/main.dart` mein Supabase startup par initialize hota hai. Essential lines ka teaching version:

```dart
await Supabase.initialize(
  url: SupabaseConfig.url,
  publishableKey: SupabaseConfig.anonKey,
  authOptions: FlutterAuthClientOptions(
    autoRefreshToken: true,
    authFlowType: AuthFlowType.pkce,
  ),
);
```

- `url` batata hai kis Supabase project se connect karna hai.
- `publishableKey` project ke public client ko establish karti hai. Nizaaam existing config mein public legacy anon key ka variable use karta hai.
- `autoRefreshToken` authenticated session renewal configure karta hai.
- `authFlowType: AuthFlowType.pkce` flow explicitly choose karta hai. Nizaaam ki installed SDK version mein PKCE default bhi hai.

Real app `SharedPreferencesLocalStorage` ke through project-specific session persistence bhi configure karti hai. Production security review mein native platform session storage ki protection, logout aur token exposure evaluate kiye jate hain.

### Step 2. AuthRepository banana

Repository ka purpose external auth service ke saath communication ko UI se isolate karna hai. Actual file `lib/features/auth/data/repositories/auth_repository.dart` ka basic Windows-specific learning version:

```dart
Future<bool> signInWithGoogle() {
  return Supabase.instance.client.auth.signInWithOAuth(
    OAuthProvider.google,
    redirectTo: 'io.supabase.mobileshop://login-callback/',
    authScreenLaunchMode: LaunchMode.externalApplication,
  );
}
```

`OAuthProvider.google` Supabase ko Google provider choose karne ko kehta hai. `redirectTo` Supabase callback ke baad app ka destination hai. `externalApplication` system browser launch karta hai. `Future<bool>` launch result indicate karta hai. Successful browser launch ke baad user abhi Google screen par ho sakta hai. Auth event aur received session se actual login complete hone ka pata chalta hai.

Actual repository `googleOAuthRedirectUrl()` helper use karti hai. Native platform par registered URI aur web par current browser application URL calculate hota hai. `kIsWeb` ke through launch mode platform ke hisaab se set hota hai.

[Flutter signInWithOAuth reference](https://supabase.com/docs/reference/dart/auth-signinwithoauth).

### Step 3. AuthController aur button state

Riverpod controller mein UI operation ki state manage hoti hai. Conceptual learning code:

```dart
Future<bool> loginWithGoogle() async {
  if (state.isLoading) return false;
  state = const AsyncLoading();

  try {
    final launched = await repository.signInWithGoogle();
    if (!launched) {
      throw const AuthException('Could not open Google sign-in');
    }
    state = const AsyncData(null);
    return true;
  } catch (error, stackTrace) {
    state = AsyncError(error, stackTrace);
    return false;
  }
}
```

`async/await` browser launch operation wait karta hai. `try/catch` launch failure handle karta hai. `AsyncLoading` duplicate clicks during launch limit karta hai. Launch finish hone par button phir available ho sakta hai, jaise user browser close karke retry karna chahe.

Actual Nizaaam controller pending Google attempt track karta hai aur auth stream se callback success/error observe karta hai. Isse OAuth callback ke errors UI ko show hote hain. Controller dispose par subscription cancel hoti hai.

### Step 4. UI se flow start karna

```dart
FilledButton(
  onPressed: () async {
    await ref.read(authControllerProvider.notifier).loginWithGoogle();
  },
  child: const Text('Continue with Google'),
)
```

Nizaaam `SocialLoginButton` use karti hai, jo login aur signup screens par present hai. UI controller ko call karti hai. Controller repository ke through Supabase call karta hai. Is layering se launch aur error handling ko unit test karna aasaan hota hai.

### Step 5. Authentication callback observe karna

Supabase SDK ka `onAuthStateChange` ek stream hai. Callbacks asynchronously receive hote hain. Example:

```dart
final subscription = supabase.auth.onAuthStateChange.listen(
  (authState) {
    if (authState.event == AuthChangeEvent.signedIn) {
      final userId = authState.session?.user.id;
      // Resolve user profile and navigate according to access.
    }
  },
  onError: (Object error, StackTrace stackTrace) {
    // Update UI with the authentication error.
  },
);
```

Important events mein `initialSession`, `signedIn`, `signedOut`, `tokenRefreshed`, `userUpdated` aur `passwordRecovery` shamil hain. `StreamSubscription` ko appropriate lifecycle end par cancel karo.

`supabase.auth.currentSession` current SDK session return karta hai. `supabase.auth.currentUser` us session ki user identity access karne ka convenient method hai. Local UI logged-in status session se derive ho sakta hai. Protected backend operations token validity aur account permissions verify karti hain. New login ke baad SDK session persist karta hai, isliye relaunch par cached session restore ho sakta hai.

### Step 6. Routing aur business setup

Nizaaam ke router mein `AuthRouterRefresh` auth state changes par GoRouter ko notify karta hai. Existing auth listener signed-in user ka business profile ensure karta hai. Router identity aur account state check karta hai, phir:

- New/incomplete shop profile → shop setup screen.
- Existing shop ke liye branch selection required → branch selection.
- Active aur properly configured account → dashboard.
- Revoked or suspended identity → relevant access handling.

Google sign-in complete hone par existing app onboarding rules apply hote hain. Login button ko initial browser-launch result par dashboard navigate karwana premature hoga. Auth state event aur router ke verified setup decision ka wait correct flow establish karta hai.

### Nizaaam ki file map

| File | Responsibility |
|---|---|
| `lib/main.dart` | Supabase initialization aur session settings |
| `lib/features/auth/data/repositories/auth_repository.dart` | Google OAuth request |
| `lib/features/auth/domain/auth_redirect.dart` | Platform-specific callback URL |
| `lib/features/auth/presentation/providers/auth_provider.dart` | Riverpod state, auth events aur profile setup listener |
| `lib/features/auth/presentation/screens/login_screen.dart` | Google sign-in button |
| `lib/features/auth/presentation/screens/signup_screen.dart` | Google sign-up/sign-in entry |
| `lib/config/router/app_router.dart` | Auth-based navigation |
| `lib/features/onboarding/data/repositories/setup_flow_repository.dart` | Profile, shop aur branch setup |
| `windows/runner/main.cpp` | Windows protocol registration aur callback forwarding |
| `android/app/src/main/AndroidManifest.xml` | Android URI intent filter |
| `ios/Runner/Info.plist` | iOS URL scheme registration |

## 14. Other authentication flows aur kab use hote hain

| Flow | Use case |
|---|---|
| Authorization code + PKCE | Browser OAuth login, native Flutter aur modern application sign-in. Nizaaam is flow ko use karta hai. |
| Client credentials | Trusted machine-to-machine access, service ki own credentials ke sath |
| Device authorization | TV ya limited-input devices jahan consent doosre browser/device par hota hai |
| Refresh token grant | Existing authorized session/API access renew karna |
| Implicit grant | Historical OAuth browser flow jo token browser redirect mein deliver karta tha. Current security guidance authorization code-based flow prefer karti hai. |
| Resource owner password credentials | Legacy OAuth grant jahan application user credentials receive karti thi. Current OAuth security guidance is grant ko retire karti hai. |

Native Google SDK approach mein platform integration se Google ID token hasil kiya ja sakta hai. Flutter phir Supabase `signInWithIdToken` use kar sakta hai. Browser-based `signInWithOAuth` Windows integration ke liye natural fit hai aur native credential manager integration ki additional configuration bachata hai.

[OAuth security best practices](https://www.rfc-editor.org/info/rfc9700/), [Supabase Google authentication platform examples](https://supabase.com/docs/guides/auth/social-sign-in/auth-google).

## 15. Testing aur common errors

Google configuration complete hone ke baad Windows app se real Google account choose karo. Browser callback complete hone par Supabase Auth Users mein correct identity aur Table Editor mein matching business profile verify karo. Existing shop account aur new test account dono ka route separately inspect karo.

| Situation | Expected result |
|---|---|
| New Google user, signup allowed | Supabase identity aur existing shop onboarding flow |
| Existing Google-linked shop user | Same user UUID aur existing permitted shop data |
| Browser close without completion | App accessible, Google retry possible |
| Consent denied | Callback error handling, suitable retry |
| Expired access token | SDK session refresh ya required re-authentication |
| App restart with valid session | Session restore and router checks |
| Sign out | Local authenticated state clear, auth route available |
| User requests another tenant's records | Backend RLS/action policies deny unauthorized access |

Common troubleshooting.

| Error / symptom | Likely cause and check |
|---|---|
| `redirect_uri_mismatch` | Google Cloud mein Supabase callback exactly match kare |
| Unsupported provider / Google disabled | Supabase Google provider enabled hai aur correct credentials saved hain |
| `access_denied` | Test audience, user's consent aur Google project configuration check karo |
| `invalid_client` | Google OAuth client ID/secret correspondence check karo |
| Invalid/expired authorization code | OAuth attempt expire/consume ho chuka ho sakta hai, fresh attempt start karo |
| PKCE verifier missing/mismatch | Same app instance/storage se original attempt complete karo; retry flows aur storage inspect karo |
| Google success, browser app mein return nahi hota | Supabase redirect allowlist aur OS custom protocol registration check karo |
| User session successful, dashboard load nahi hota | `public.users`, tenant setup, current account status, branch permissions aur router logs inspect karo |
| Authenticated request par wrong/no rows | User ID, membership, RLS restrictions aur query filters verify karo |

**Nizaaam ki current verification** — local Google launch/callback regression tests aur onboarding tests ke 17 tests pass hue aur Windows debug build successful hua. Google Cloud provider credentials ki actual save state aur real Google sign-in ka end-to-end result abhi verify hona baqi hai.

## 16. Interview mein feature explain karne ka structure

Pehle 60–90 seconds mein overall system explain karo. Phir interviewer jis layer mein interest show kare, us layer ke technical concepts discuss karo.

### English explanation to practice

> I integrated Google authentication into a Flutter multi-tenant application using Supabase Auth. The application launches an OAuth authorization request in the system browser. Google authenticates the user through OpenID Connect and returns an authorization code to Supabase's registered callback. Supabase exchanges the code using its confidential OAuth client credentials and resolves the user's identity. It then redirects to the application's registered callback with its own authorization code. The Flutter SDK completes the PKCE exchange, receives and manages the Supabase session, and observes authentication state changes for navigation. Application authorization is enforced through stored tenant and branch membership, roles, and Postgres Row Level Security. I also tested browser launch errors, callback errors, retry handling and existing onboarding rules locally. A live provider test requires the Google credentials and redirect URLs to be configured.

### Technical vocabulary to remember

| Term | One-line explanation |
|---|---|
| Authentication | Establish identity |
| Authorization | Determine permissions for an authenticated identity |
| Federated login | Use an external identity provider to establish app login |
| OAuth 2.0 | Delegated API authorization framework |
| OIDC | Identity layer built on OAuth 2.0 |
| Client ID | Public identifier of the registered OAuth client |
| Client Secret | Confidential credential for server-side client authentication |
| Consent | User approval of requested scopes |
| Redirect URI | Registered destination for the authorization response |
| Deep link | A URI that the operating system routes into an app |
| Authorization Code | Temporary credential exchanged for tokens |
| PKCE | Binds code redemption to the initiating client instance |
| Access token | Credential used to access protected resources |
| Refresh token | Credential to renew token access/session |
| ID token | Signed statement of authenticated identity for a client |
| JWT | Encoded token format containing claims and integrity protection |
| Session | Authenticated relationship and token lifecycle |
| Identity linking | Connect multiple provider identities to the same user |
| RLS | Record-level authorization enforced inside Postgres |

Study this order so the complete flow becomes explainable. Begin with user identity and permissions, identify the client and providers, walk through the two callbacks and code exchanges, then explain token refresh, database identity mapping and authorization.
