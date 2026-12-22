# IP addresses and CIDR blocks

`10.20.0.0/16` appears in the first command of the next level. Choosing it badly is a mistake you live with for years,
because the main address range of a network on AWS cannot be changed. This lesson makes that notation readable.

## Learning objectives

- Explain what the number after the slash means.
- Name the private ranges.
- Decide whether two ranges overlap, and split a range.

## Explanation

An IPv4 address is a 32-bit number, written as four numbers from 0 to 255. A **CIDR block** is a range of addresses: a
first address and a **prefix length**, which says how many bits are fixed.

```text
10.20.0.0/16

00001010.00010100 . 00000000.00000000
└── 16 fixed bits ┘ └─ 16 free bits ─┘   2^16 = 65,536 addresses
```

A **longer** prefix fixes more bits and leaves a **smaller** block. Each step halves it:

| Prefix | Addresses | The fixed part ends after |
| --- | --- | --- |
| `/8` | 16,777,216 | the first number |
| `/16` | 65,536 | the second number |
| `/20` | 4,096 | in the middle of the third |
| `/24` | 256 | the third number |
| `/28` | 16 | in the middle of the fourth |
| `/32` | 1 | a single address |

`0.0.0.0/0` fixes nothing, so it means **every address**. You will see it in routes and in firewall rules.

### Private and public addresses

Three ranges are reserved for private networks. Routers on the internet do not carry them:

| Range | Size |
| --- | --- |
| `10.0.0.0/8` | 16.8 million |
| `172.16.0.0/12` (up to `172.31.255.255`) | 1 million |
| `192.168.0.0/16` | 65,536. Your home router probably uses it |

A machine with a private address needs something to translate it before it can reach the internet. On AWS that is the
internet gateway, together with a public address, or a NAT gateway.

### Overlaps

Two networks can be connected only if their ranges do not overlap. If both use `10.0.0.0/16`, an address such as
`10.0.5.7` exists twice, and no router can choose. That is why companies keep a list of the ranges in use. Do not take
`10.0.0.0/16` only because every tutorial does: the office, the other team, and the company you buy next year did that
too.

## Example

[`examples/cidr.py`](examples/cidr.py) uses only Python's standard library, and no AWS:

```bash
python3 04-networking/00-prerequisites/examples/cidr.py
```

```text
10.20.0.0/16 has 65,536 addresses, from 10.20.0.0 to 10.20.255.255
/16: 65,536 addresses, mask 255.255.0.0
/20:  4,096 addresses, mask 255.255.240.0
/24:    256 addresses, mask 255.255.255.0
/28:     16 addresses, mask 255.255.255.240
10.20.7.15 in 10.20.0.0/16 -> True
10.21.0.1 in 10.20.0.0/16 -> False
10.20.0.0/16 overlaps 10.20.128.0/17 -> True
10.20.0.0/16 overlaps 10.21.0.0/16 -> False
256 subnets of /24, starting with 10.20.0.0/24 10.20.1.0/24 10.20.2.0/24 10.20.3.0/24
error: 10.20.1.0/20 has host bits set
```

The mask is the older way to write the prefix length. The last line is a common typing error: a `/20` has 4,096
addresses, so it can start at `10.20.0.0` or `10.20.16.0`, and not at `10.20.1.0`.

## Common mistakes

- **Reading a larger prefix as a larger block.** `/28` is tiny, and `/8` is huge.
- **Thinking that `172.20.0.0` is public.** The private range goes from `172.16` to `172.31`.
- **Planning only for today.** Leave gaps between subnets, so that a tier can grow.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--addresses-and-blocks).

## Further reading

- [Python `ipaddress` module](https://docs.python.org/3/library/ipaddress.html)
- [RFC 1918, private address ranges](https://www.rfc-editor.org/rfc/rfc1918)
