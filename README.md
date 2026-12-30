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
@derive(http.Api)
service Api {
    @http.get(path: "/")
    fn index() -> Greeting
}

layer Api.Live: Api {
    fn index() -> Greeting { Greeting { message: "Hello from Spleen" } }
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
