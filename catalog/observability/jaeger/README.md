# Jaeger

**Jaeger** is a CNCF distributed-tracing platform. Where metrics tell you *that*
something is slow and logs tell you *what* a single service said, **traces** tell
you *where in a chain of services* a request spent its time and where it failed.
Each request becomes a **trace** made of **spans** (one per hop/operation);
Jaeger collects those spans, stores them, and lets you explore them in a UI —
flame-graph timelines, service dependency graphs, and "why was this request
slow?" drill-downs.

Apps emit spans using **OpenTelemetry (OTLP)**; Jaeger is the backend that
receives, stores and visualizes them. It's the tracing leg of the classic
observability trio (metrics → Prometheus/Grafana, logs → Loki, **traces →
Jaeger**).

This package runs the **all-in-one** image (collector + query + UI in one
container) — the standard single-node / home-lab deployment.

> **Jaeger v2.** This is Jaeger **v2**, which is built on the OpenTelemetry
> Collector. The image lives on the project's own registry,
> `cr.jaegertracing.io/jaegertracing/jaeger`. The old Docker Hub image
> `jaegertracing/all-in-one` is the legacy v1 line (stuck at 1.76.0) — don't use
> it for new deployments.



<p align="center">
  <img src="../../../assets/logos/jaeger_tracing.svg" width="180">
</p>

<br>


## Official container image

- Image: `cr.jaegertracing.io/jaegertracing/jaeger`
- Docs: <https://www.jaegertracing.io/docs/latest/getting-started/>
- Source: <https://github.com/jaegertracing/jaeger>

## Deployment Notes

- **Single container** (all-in-one): the OTLP/Jaeger/Zipkin receivers, the
  collector, the query service and the UI, together. Perfect for one node; for
  scale you'd split collector/query and use external storage.
- **⚠️ Storage is in-memory by default.** All-in-one keeps traces in RAM —
  **they're lost on restart** and bounded by memory. That's the expected
  home-lab/demo mode. For persistence you mount a v2 `config.yaml` and pick a
  backend:
  - **Badger** — local file storage, single-node, zero extra containers (best
    home-lab persistent option);
  - **Elasticsearch / OpenSearch / Cassandra** — for real scale.
  Uncomment the `command:`/`volumes:` block in the compose and point
  `--config /jaeger/config.yaml` at your config (see the v2 storage docs). This
  package ships in-memory by default to keep it to one container.
- **Ports:**
  - **16686** — the Jaeger UI (and query API).
  - **4317** — OTLP over **gRPC** (apps send traces here).
  - **4318** — OTLP over **HTTP** (`/v1/traces`).
  - *(optional)* 5778 remote sampling, 9411 Zipkin compat — left commented.
- **How apps reach it:** instrument your app with OpenTelemetry and point its
  exporter at Jaeger. Containers on the shared `tracing` network use the service
  name — e.g. `OTEL_EXPORTER_OTLP_ENDPOINT=http://jaeger:4318`. Apps on the LAN
  use the host's IP on 4317/4318 (that's why those ports default to `0.0.0.0`).
- **UI bind:** the UI has **no authentication**, so it binds to `127.0.0.1` by
  default — reach it through your reverse proxy with auth in front.
- **No in-container healthcheck:** the v2 image is a minimal Go binary with no
  shell/curl and no health port enabled by default (same as our distroless
  Keycloak/Headscale/Gatus). Watch the UI on `:16686` externally with Gatus or
  Uptime Kuma; the restart policy handles hard crashes.
- **Resource footprint:** light, but **in-memory storage grows with trace
  volume** — the `mem_limit` both protects the host and effectively caps how
  many traces are retained. Bump it or move to persistent storage if you trace a
  lot.

## Example Use

- A **tracing backend for your own services** — instrument an app with
  OpenTelemetry and watch requests flow across containers, finding the slow hop.
- The **traces** corner of your observability stack, alongside your existing
  Prometheus/Grafana (metrics) and Loki (logs).
- **Learning OpenTelemetry/OTLP** hands-on: send spans from a small app and
  explore them in the UI.
- A portfolio piece showing you understand the **three pillars of
  observability**, not just dashboards.

## Security / hardening

- **UI bound to localhost + reverse proxy + auth** — there's no built-in login,
  so never expose `:16686` to the LAN/internet raw (hardening/network-and-access/07, /09).
- **Mind what traces contain.** Spans can carry URLs, headers, SQL, even
  payloads depending on instrumentation — treat the trace store as sensitive and
  scrub/limit span attributes in your app's OTel config.
- Level-1 hardening (`no-new-privileges` + resource limits) applied. While
  storage is in-memory the binary writes nothing to disk, so it's an excellent
  **`read_only: true` + `cap_drop: ALL`** candidate (shown commented); revisit if
  you switch to Badger persistence, which needs a writable data volume.
- **Pin the image** (`JAEGER_VERSION`) for reproducible deploys
  (hardening/supply-chain/20).

## Thanks

To the **Jaeger** maintainers and the CNCF, and to the OpenTelemetry project
Jaeger v2 is built on.

## Links

- Getting started: <https://www.jaegertracing.io/docs/latest/getting-started/>
- Storage backends (persistence config): <https://www.jaegertracing.io/docs/latest/deployment/>
- Source: <https://github.com/jaegertracing/jaeger>
