# App Manager Compatibility

Short checklist for packaging a Docker application for installation through KEB App Manager on a NOA device.

## Required artifacts

- `ServiceManifest.json`
- `PackageManifest.json`
- Docker image as `.tar.gz`

Keep the service name, version and image tag consistent in all artifacts.

## Application

The server must:

- Listen on `0.0.0.0`.
- Read deployment settings from environment variables provided by `ServiceManifest.json`.
- Support configurable frontend and API prefixes such as `/my-app` and `/service/my-app`.
- Remove those prefixes before passing requests to the static-file or API handler.
- Provide a health endpoint.
- Use relative frontend asset paths such as `./styles.css` and `./app.js`.

Typical runtime settings:

```js
const HOST = process.env.HOST || "0.0.0.0";
const PORT = Number(process.env.URL_PORT || process.env.PORT) || 5178;
const FRONTEND_BASE = normalizeBasePath(process.env.FRONTEND_BASE || "/my-app");
const API_BASE = normalizeBasePath(process.env.API_BASE || "/service/my-app");
```

## Dockerfile

Do not define deployment-specific variables such as `HOST`, `URL_PORT`, `FRONTEND_BASE` or `API_BASE` in the Dockerfile. App Manager adds them from the service manifest.

The Dockerfile should:

- Install all runtime dependencies.
- Copy all files needed at runtime.
- Run as a non-root user.
- Expose the application port.
- Start the server directly.

If build tools such as Rollup are used at runtime, keep them in the final image. Copy `tsconfig.json` when the runtime build depends on it.

## Service manifest

Use the schema supported by the installed App Manager version. Do not add an `id` field if the schema rejects it.

Important fields:

- `name` and `version`
- `requiredNoaCoreVersion`, if required
- `metadata`
- `config.network`, normally the network used by `kebnoahub`
- `config.environmentVariables`
- `config.hubConfig.proxyConfigs`
- `config.hubConfig.tileConfig`

`hubConfig` belongs inside `config`.

## Package manifest

The `services` entry must exactly match the service manifest:

```json
"services": [
 {
  "name": "MyService",
  "version": "1.0.0"
 }
]
```

Names and versions are case-sensitive.

## Build and package

ARM64 example:

```bash
docker buildx build  --builder multiarch-builder  --platform linux/arm64  -t my-service:1.0.0  --load  .

docker save my-service:1.0.0  | gzip -9 > my-service-1.0.0.tar.gz
```

Verify the result:

```bash
docker image inspect my-service:1.0.0  --format '{{.Os}}/{{.Architecture}}'

gzip -t my-service-1.0.0.tar.gz
```

Tagging an image does not change its architecture.

## Installation checks

```bash
docker ps
docker logs <container>
```

The app and `kebnoahub` must share a Docker network:

```bash
docker inspect <container> kebnoahub  --format '{{.Name}}:{{range $name, $network := .NetworkSettings.Networks}} {{$name}}{{end}}'
```

Test the service from that network before testing through NOA Hub:

```bash
docker run --rm --network redis_network curlimages/curl:latest  -i http://<container>:<port>/service/my-app/health
```

Then verify that NOA Hub registered the configured proxy paths and test them through device port `8515`.

## Common failures

- **`exec format error`**: wrong architecture or missing QEMU support.
- **`No such image`**: `image.link` does not match the image tag inside the archive.
- **Internal request works, Hub request fails**: wrong Docker network or missing Hub proxy registration.
- **Static files return 404**: asset URLs are not relative or the frontend prefix is not removed.
- **API returns 404**: frontend uses the wrong API prefix or the server does not remove `API_BASE`.
- **`No container for service`**: service name, version, image link or package reference do not match.
