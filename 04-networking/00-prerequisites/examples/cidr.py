"""CIDR blocks with Python's own ipaddress module: sizes, membership, overlaps, and splitting."""

from ipaddress import ip_address, ip_network

shop = ip_network("10.20.0.0/16")
print(shop, "has", f"{shop.num_addresses:,}", "addresses, from", shop[0], "to", shop[-1])

# Each step in the prefix halves the block.
for prefix in (16, 20, 24, 28):
    print(f"/{prefix}: {ip_network(f'10.20.0.0/{prefix}').num_addresses:>6,} addresses, mask", ip_network(f"10.20.0.0/{prefix}").netmask)

# Is an address inside a block?
for address in ("10.20.7.15", "10.21.0.1"):
    print(address, "in", shop, "->", ip_address(address) in shop)

# Two networks can only be connected if their blocks do not overlap.
for other in ("10.20.128.0/17", "10.21.0.0/16"):
    print(shop, "overlaps", other, "->", shop.overlaps(ip_network(other)))

# Split the block into /24 subnets, and take the first four.
subnets = list(shop.subnets(new_prefix=24))
print(len(subnets), "subnets of /24, starting with", *subnets[:4])

# A block must start at a multiple of its size.
try:
    ip_network("10.20.1.0/20")
except ValueError as error:
    print("error:", error)
