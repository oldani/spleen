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

## Working on Spleen

- `spleen/`: the library
- `cli/`: the `spleen` command
- `examples/hello/`: the app `spleen new` creates

```sh
blood check && blood lint && blood test
blood build spleen_cli.main -o bin/spleen
```
