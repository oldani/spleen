# Spleen

A JSON web framework for [Blood](https://github.com/anomalyco/blood). Early days: not for production.

```sh
curl -fsSL https://raw.githubusercontent.com/oldani/spleen/main/install.sh | sh
spleen new my-app
cd my-app
spleen server
```

Your app is now on http://localhost:8080, and restarts when you edit a `.blood` file or `.env`.

```blood
@derive(spleen.Api)
service Api {
    @http.get(path: "/")
    fn index() -> Greeting
}

layer Api.Live: Api {
    fn index() -> Greeting { Greeting { message: "Hello from Spleen" } }
}
```

## Errors

Declare an app's errors as an enum, and give each one a status:

```blood
@derive(spleen.Error)
enum NoteError {
    @spleen.Error(status: 404)
    Missing { id: u64 },
    @spleen.Error(status: 409)
    Locked { by: str },
}
```

A route lists the errors it can fail with:

```blood
fn get(id: u64) -> Note fails { NoteError } {
    fail .Locked { by: "ana" }
}
```

The name becomes the `code`, and the fields become the data:

```json
{"error":{"code":"locked","by":"ana"}}
```

Three errors are ready to use:

| Error | Status | Code |
|---|---|---|
| `std.NotFound` | 404 | `not_found` |
| `spleen.Unauthorized` | 401 | `unauthorized` |
| `spleen.Forbidden` | 403 | `forbidden` |

Blood's own lookups fail with `std.NotFound`, so a missing item is a 404 with no extra code:

```blood
fn get(id: u64) -> Note fails { std.NotFound } {
    Note { text: notes.get(id)? }
}
```

Spleen answers bad requests in the same format, before your code runs:

| Problem | Status | Code |
|---|---|---|
| Unknown URL | 404 | `route_not_found` |
| Wrong method | 405 | `method_not_allowed` |
| Broken JSON or encoding | 400 | `bad_request` |
| JSON body without a JSON `Content-Type` | 415 | `unsupported_media_type` |
| Missing or wrong value | 422 | `invalid` |

`invalid` says which field is wrong. Its code is `required`, `invalid` or `duplicate`:

```json
{"error":{"code":"invalid","fields":[{"field":"title","code":"required"}]}}
```

Malformed or oversized HTTP requests are refused before routing, and still get plain text.

## Validation

A type used as a JSON body derives `spleen.Input`. Every field is checked before your handler runs, and
the reply lists every problem:

```blood
@derive(std.Json, spleen.Input)
struct Signup {
    @spleen.Input(email: true)
    email: str,
    @spleen.Input(min: 8, max: 72)
    password: str,
    @spleen.Input(min: 18)
    age: Option<u64>,
}
```

```json
{"error":{"code":"invalid","fields":[
  {"field":"email","code":"invalid_email"},
  {"field":"password","code":"too_short","min":8}
]}}
```

- Types are strict: `"5"` is not a number and `"true"` is not a bool. Both are `invalid`, with the type
  that was `expected`.
- The reply never repeats the value that was sent.
- A field is `required` unless it is an `Option`. Unknown fields are ignored.
- Nested fields carry their path, such as `address.city` or `tags[2].name`.

| Rule | Text | Numbers | Lists |
|---|---|---|---|
| `min` | `too_short` | `too_small` | `too_few` |
| `max` | `too_long` | `too_big` | `too_many` |
| `email` | `invalid_email` | | |

The reply includes the `min` or `max` that was broken. A number that doesn't fit its Blood type, such as
256 for a `u8`, is `too_big` or `too_small` too.

A field with a fixed set of values is an enum. Any other text is `not_allowed`:

```blood
@derive(std.Json, spleen.Input)
@std.Json(rename_all: "snake_case")
enum Status { Draft, InReview, Published }
```

It accepts the names `std.Json` writes, and lists them when it refuses one:

```json
{"field":"status","code":"not_allowed","allowed":["draft","in_review","published"]}
```

If the JSON uses another name for a field, set it for both derives:
`@std.Json(rename: "firstName")` and `@spleen.Input(rename: "firstName")`.

Rules that only your code can check use the same format:

```blood
fn signup(form: Signup) -> User fails { spleen.Invalid } {
    if is_taken(form.email) { fail spleen.Invalid.field("email", "taken") }
    ...
}
```

Query parameters, headers, cookies and forms are checked too, but report only the first problem.

## Settings

Describe your app's settings as a struct:

```blood
@derive(spleen.Settings)
struct Settings {
    port: u16 = 8080,
    app_name: str,
    database_url: std.Redacted<str>,
    sentry_url: Option<str>,
}
```

Load it when the app starts, and pass it to the layers that need it:

```blood
layer Api.Live(settings: view Settings): Api {
    fn index() -> Greeting { Greeting { message: "Hello from ${settings.app_name}" } }
}

pub fn main() fails { spleen.InvalidSettings, std.sys.IoError, http.RouteConflict } {
    provide { std.sys.Host } {
        let settings = spleen.settings<Settings>()?
        provide { Api.Live(settings), Api.Http.App } { spleen.serve(settings.port)? }
    }
}
```

Each field is read from the variable with its name in upper case, so `app_name` is `APP_NAME`. The
environment wins over a `.env` file in the folder you start the app from, and `.env` wins over the
default. Keep `.env` out of git.

If any setting is missing or wrong, the app lists them all and doesn't start:

```
spleen: configuration error (2 issues):
  1. PORT: invalid value: expected u16, got <REDACTED> (from env PORT)
  2. APP_NAME: missing: required configuration key
```

- A field is required unless it has a default or is an `Option`.
- A field can be `str`, `bool`, `u16`, `u64`, `i64` or `std.Redacted<str>`. For another type of your own,
  such as an enum, write an `impl config.Value` and add Blood's `config` package to your app.
- Use `std.Redacted<str>` for secrets. It prints as `<REDACTED>`; `settings.database_url.expose()` gives
  the value.

## Working on Spleen

- `spleen/`: the library
- `cli/`: the `spleen` command
- `examples/hello/`: the app `spleen new` creates

```sh
blood check && blood lint && blood test
blood build spleen_cli.main -o bin/spleen
```
