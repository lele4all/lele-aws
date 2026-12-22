# Challenge — The shop network

The LeLe Shop moves to its own production network. Design it on paper, create it with a script, and explain every rule.
A checker reads the result with `describe` calls.

## The situation

- The office uses `10.0.0.0/16`, and the VPC `lele-shop` uses `10.20.0.0/16`. Both will be connected to the new network
  one day.
- Customers reach a load balancer on port 443. It forwards to the application on port 8000. The application uses
  PostgreSQL on port 5432.
- The application may grow to 1,000 containers in each zone, and each one needs an address.
- The application reads product photos from S3. The database needs nothing from outside.
- There is no budget for a NAT gateway.

## Requirements

Write `create-network.sh`, or a Python script, that creates:

1. A VPC with the `Name` tag `lele-shop-prod`.
2. Subnets for three tiers in two Availability Zones, each with the tag `Tier`: `public`, `app`, or `data`.
3. Routes so that only the public tier has a way to the internet, and a subnet that somebody adds later is private.
4. A free way to S3 for the app tier, and not for the data tier.
5. The security groups `lb`, `app`, and `db`, with one inbound rule each, and a description on every inbound rule.
6. No outbound rules in `db`: a database never needs to start a connection here.

With AWS Emulator running and the profile sourced, from the repository root:

```bash
python3 04-networking/02-intermediate/challenges/shop-network/check_network.py
```

## Acceptance criteria

- The checker prints 18 lines that start with `ok`.
- Your script works twice in a row, with
  `python3 04-networking/01-beginner/examples/tools/delete_vpc.py lele-shop-prod` in between.
- You wrote a decision record of one page with a diagram: the address plan, why each inbound rule exists, what you left
  out, and what the network costs per month on real AWS. The ADRs in [`docs/adr/`](../../../docs/adr/README.md) show the
  format.

Then answer these questions in the record:

- The outbound rules of `db` are empty. Why do its answers still reach the application?
- What is the first thing that stops working if zone `us-east-1a` fails? What must be true for customers not to notice?
- The payments team needs to call an API on the internet next month. What changes, and what does it cost?

## Going further

- Restrict the outbound rules of `lb` and `app` too. Which rule does `app` need for S3?
- Add an endpoint policy for one bucket.
- Draw the result with [`draw_network.py`](../../01-beginner/examples/draw_network.py), and compare it with your diagram.

No solution is provided. Share your design in
[Discussions](https://github.com/lele4all/lele-playground/discussions) if you want feedback.
