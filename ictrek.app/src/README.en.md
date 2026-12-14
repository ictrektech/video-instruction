# Video Instruction

## Offline startup

Once installation has completed and the images are present locally, booting or restarting the app offline reuses those images, and the platform stops contacting the external registry.

Whether the app starts is still decided by the platform's external-resource readiness gate: both services start only after the app storage space and other required resources are ready and the platform has created the `/var/run/vos/apps/com.ictrek.video-structure` runtime directory. The app package does not create that directory itself and does not disable the gate, so data is not written to the system disk before the storage volume is mounted. The application storage volumes and the V-Scheduler model gateway used by describe must still be ready, and the target images must be prepared before first installation or an upgrade.

This startup behavior does not change service API paths, authentication, requests, or responses.

When upgrading, keep the app storage and select `amd-cpu` for `amd` or `arm-cpu` for `arm`. Supply the new `profiles` explicitly when upgrading over the VOS API. Select the matching old Profile on rollback. Application APIs stay the same.

Video scene detection (scene-detect) and video structuring (structure) dual-service app for other VOS platform apps.

## Capabilities

- **scene-detect (default host port 48910)**: ffprobe metadata → PySceneDetect scene boundaries, returns `scenes[]`
- **structure (default host port 48911)**: per-scene frame grids → staging → tar artifact pull delivery; optional VLM scene descriptions (describe)
- **Integration guide page**: navigation "Video Structure → Integration Guide", a same-origin iframe with the full HTTP API reference

## Integration Notes

1. **Base URLs** (direct, recommended): `http://<host>:48910` / `http://<host>:48911`
2. **Gateway URLs**: `http://${VOS_HOST_GW_IP}:${VOS_API_GW_PORT_INTERNAL}/api/com.ictrek.video-structure/{scene|structure}`
3. **Always pass `video_path` as an `http(s)://` URL** reachable from the service containers (use `172.17.0.1` on the same host, never `localhost`). Local-path mode requires identical mounts across containers and is not recommended.
4. Async jobs: submit → poll `GET .../jobs/{id}` until `succeeded` → download artifact → `DELETE` to release staging.
5. Business errors return HTTP 200 — **judge success by the response body `code` only**.

See the in-app "Integration Guide" page for the full API contract.

## Deployment Topology

One app with two containers (scene-detection + structure) sharing the `data/` volume (jobs/queue SQLite) and `staging/` volume (artifacts). **Both containers must be scheduled on the same host.**

## Configuration

Collected at install time via `configs.yml`, keeping only the essentials: the two host ports (default 48910/48911) and the default LLM config for describe (base URL / key / model name). Everything else uses built-in server defaults.

On VOS with Traefik v3, opening the app root directly in a browser redirects to its VOS page. Embedded pages and API requests use their existing routes.
