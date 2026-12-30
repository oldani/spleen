# Spleen

A JSON web framework for [Blood](https://github.com/anomalyco/blood). Early days: not for production.

```sh
curl -fsSL https://raw.githubusercontent.com/oldani/spleen/main/install.sh | sh
spleen new my-app
cd my-app
spleen server
```

Your app is now on http://localhost:8080, and restarts when you edit a `.blood` file.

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
| Missing or wrong value | 422 | `invalid` |

`invalid` says which field is wrong. Its code is `required`, `invalid` or `duplicate`:

```json
{"error":{"code":"invalid","fields":[{"field":"title","code":"required"}]}}
```

Only the first wrong field is reported. Malformed or oversized HTTP requests are refused
before routing, and still get plain text.

## Working on Spleen

- `spleen/`: the library
- `cli/`: the `spleen` command
- `examples/hello/`: the app `spleen new` creates

```sh
blood check && blood lint && blood test
blood build spleen_cli.main -o bin/spleen
```
