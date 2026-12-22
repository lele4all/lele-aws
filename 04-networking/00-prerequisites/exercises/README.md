# Exercises — 00 Prerequisites

Try the exercise on paper before you use Python, and before you open the solution.

## Exercise 1 — Addresses and blocks

Lesson: [IP addresses and CIDR blocks](../01-ip-addresses-and-cidr.md)

1. How many addresses have a `/22` and a `/26`?
2. Which of these are private: `10.255.0.1`, `172.32.0.5`, `192.168.1.1`, `172.31.9.9`, `100.20.3.4`?
3. Do `10.20.16.0/20` and `10.20.24.0/24` overlap?
4. The office uses `10.0.0.0/16` and another team uses `10.20.0.0/16`. Choose a `/16` for a new network. Then plan six
   subnets in it: two for load balancers with 250 addresses each, two for applications with 1,000 each, and two for
   databases with 50 each. Leave room to grow.

<details>
<summary>Solution</summary>

- **1.** 2^(32−22) = 1,024 and 2^(32−26) = 64.
- **2.** `10.255.0.1`, `192.168.1.1`, and `172.31.9.9`. `172.32.0.5` is just outside the range.
- **3.** Yes. `10.20.16.0/20` goes from `10.20.16.0` to `10.20.31.255`, so it contains `10.20.24.0/24`.
- **4.** One of many good answers, in `10.40.0.0/16`:

  | Purpose | Zone a | Zone b | Free after it |
  | --- | --- | --- | --- |
  | Load balancers | `10.40.0.0/24` | `10.40.1.0/24` | up to `10.40.15.255` |
  | Applications | `10.40.16.0/22` | `10.40.20.0/22` | up to `10.40.31.255` |
  | Databases | `10.40.32.0/24` | `10.40.33.0/24` | everything above |

  A `/22` has 1,024 addresses. A `/26` would be enough for 50 databases, and a `/24` costs nothing more and is easier to
  read.

Check the plan:

```bash
python3 - <<'PY'
from ipaddress import ip_network
from itertools import combinations

plan = ["10.40.0.0/24", "10.40.1.0/24", "10.40.16.0/22", "10.40.20.0/22", "10.40.32.0/24", "10.40.33.0/24"]
blocks = [ip_network(block) for block in plan]
print(all(block.subnet_of(ip_network("10.40.0.0/16")) for block in blocks))
print(any(a.overlaps(b) for a, b in combinations(blocks, 2)))
PY
```

```text
True
False
```

You will build a network like this in the challenge of level 02.

</details>
