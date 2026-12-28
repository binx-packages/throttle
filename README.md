# throttle

Limits for the routes of a web server, for [BinX](https://binx-lang.org): who comes too often gets a 429 that says when to come back. It's Laravel's `throttle` middleware. [limit](https://github.com/binx-packages/limit) does the counting.

```binx
import http
import limit
import throttle

fn main() -> ! {
  let slow = throttle.by_ip(limit.per_minute(60))
  let orders = http.routes().get("/orders", list_orders).around(slow.protect)
  orders.serve(8080)
}
```

With `limit.per_minute(5)`, the sixth request at once gets:

```
HTTP/1.1 429 Too Many Requests
Retry-After: 12
RateLimit-Limit: 5
RateLimit-Remaining: 0
RateLimit-Reset: 60
RateLimit-Policy: 5;w=60

{"error":"too many requests: try again later"}
```

## Installing

```sh
binx add github.com/binx-packages/limit
binx add github.com/binx-packages/throttle
binx allow throttle
```

It's apart from `limit` because it imports `http`, which counts as using the network: that is what `binx allow` allows. It opens no connection itself. A program that only counts doesn't need this package, nor that permission.

[`examples/shop.bx`](examples/shop.bx) is a whole program.

## Contents

- [Who is counted](#who-is-counted)
- [Behind a proxy](#behind-a-proxy)
- [Settings](#settings)
- [Headers](#headers)
- [So many at the same time](#so-many-at-the-same-time)
- [Compared with Go, Rust and Laravel](#compared-with-go-rust-and-laravel)
- [Limits](#limits)
- [Tests](#tests)
- [License](#license)

## Who is counted

| | |
|---|---|
| `throttle.by_ip(limiter)` | Each address. [Behind a proxy](#behind-a-proxy), say so |
| `throttle.by_header(limiter, "X-Api-Key")` | Each value of a header. Requests without it count together, as one |
| `throttle.by(limiter, fn(req) => ...)` | What your function says: a user, a shop, an address and a path |
| `throttle.everybody(limiter)` | All requests together |

A header is what the visitor writes: a new key for each request, and none is ever refused. Check the key first, or limit by address too.

The limiter can be anything `limit` makes: a sliding window, several limits at once, one that counts in Redis with other servers.

## Behind a proxy

**Behind nginx, a load balancer or Cloudflare, `by_ip` counts the proxy**, and all your visitors share one limit. Say how many proxies of yours there are in front:

```binx
let slow = throttle.by_ip(limit.per_minute(60)).behind(1)
```

The visitor's address then comes from `X-Forwarded-For`. That header isn't proof of anything: a visitor can send one too, and most proxies add to it.

```
X-Forwarded-For: 1.1.1.1, 203.0.113.7
                 ^ what the visitor wrote   ^ what your proxy saw
```

So `behind(1)` takes the last address, `behind(2)` the last but one: it counts from the right, where your proxies write, and never believes what stands before that. When there are fewer than your proxies would have written, the address that connected counts.

Two things have to be true, and only you can know them:

- **Nobody reaches the server around the proxy.** Else the whole header is what the visitor wrote. Close the port to everybody but the proxy.
- **The number is right.** Too high, and visitors choose their own address. Too low, and they share the one of a proxy.

If your proxy writes a header of its own, over what a visitor sent, such as Cloudflare's `CF-Connecting-IP`, you can use that, when nobody reaches the server around it: `throttle.by_header(limiter, "CF-Connecting-IP")`.

**IPv6**: one house has more addresses than there are visitors in the world, all with the same first 64 bits. So those 64 count as one. `ipv6_bits(128)` counts each address.

## Settings

| Setting | Default | |
|---|---|---|
| `behind(proxies)` | 0 | Proxies of yours in front of the server |
| `ipv6_bits(bits)` | 64 | How much of an IPv6 address counts |
| `only(["POST"])` | all | Only these methods |
| `skip(fn(req) => ...)` | | These pass, and aren't counted |
| `cost(fn(req) => ...)` | 1 | How many a request counts for |
| `count_when(fn(res) => ...)` | all | Counts only these answers |
| `headers(style)` | `"ratelimit"` | Which headers, below |
| `say(text)` | | The text of the 429 |
| `answer_with(fn(req, a) => ...)` | | The whole answer. The headers are added to it |
| `on_refused(fn(req, a) => ...)` | | Told of each request that is refused |

`a` is what the limiter said, a `limit.Answer`: `a.wait_ms`, `a.left`.

**Only wrong passwords.** A request takes its place when it comes, and gives it back when the answer doesn't count, so many tries at once don't get past the limit:

```binx
let wrong = throttle.by_ip(limit.per(3, 15 * 60_000))
  .count_when(fn(res) => res.code == 401)
  .say("too many wrong passwords")
```

`key_of(req)` gives the key of a request, to use with the limiter: `limiter.forget(wrong.key_of(req))`.

## Headers

| `throttle.Headers` | |
|---|---|
| `"ratelimit"` | `RateLimit-Limit`, `-Remaining`, `-Reset` (seconds) and `-Policy` |
| `"structured"` | `RateLimit: "default";r=50;t=30` and `RateLimit-Policy`, as in the newer drafts of the standard |
| `"x-ratelimit"` | `X-RateLimit-Limit`, `-Remaining` and `-Reset` (a Unix time), as GitHub |
| `"none"` | None of these |

A 429 has `Retry-After` with each of them, in seconds, rounded up. Only a request that costs more than can ever pass has none: waiting is no use to it.

With a filter inside another, a request that passes both has the numbers of the inner one.

## So many at the same time

For a page that takes long. The others get a 503:

```binx
let reports = http.routes().get("/report", report)
  .around(throttle.at_once(limit.at_once(2), fn(req) => req.ip()))
```

`throttle.address(req, proxies)` is the visitor's address behind proxies, for that function and for your logs.

## Compared with Go, Rust and Laravel

As their code was in December 2026 (tollbooth 9, tower_governor, Laravel 12):

| | throttle | tollbooth (Go) | tower_governor (Rust) | Laravel |
|---|---|---|---|---|
| By address, header or a function of yours | yes | address, path, headers, basic auth | yes | yes |
| Behind proxies | counted from the right | which header, which place | the first address of the header | trusted proxies |
| IPv6 by network | yes | yes | no | no |
| Only some methods | yes | yes | yes | by route |
| A request that costs more | yes | no | no | no |
| Count only some answers | yes | no | no | yes |
| Own message, own answer, told of refusals | yes | yes | own answer | own answer |
| `Retry-After` | yes | no | yes | yes |
| `RateLimit-*` headers | three styles | yes | `x-ratelimit` | `X-RateLimit` |
| So many at the same time, for each key | yes | no | no | no |

## Limits

- **A route that fails** (`return NotFound(...)`) has its answer made after the filter, so that one is counted but has no `RateLimit-*` headers.
- **Fetching the page isn't free**: a refused request still reached your program. Against a flood that fills the line itself, the limit belongs in the proxy.

## Tests

`./test.sh` runs 14 tests, and every line of the package. No test waits for real: `--seed 1` gives a clock that jumps.

## License

Apache-2.0: see [LICENSE](LICENSE) and [NOTICE](NOTICE).
