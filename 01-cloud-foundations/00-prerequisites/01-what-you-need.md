# What you need from lele-docker

This repository assumes you can work in a terminal, use Git, and run Docker. You do not need to be an expert: the
prerequisites level of [`lele-docker`](https://github.com/lele4all/lele-docker) covers all three, and this lesson tells
you exactly which parts to do first.

## Learning objectives

- Check that your machine is ready for the lessons.
- Find the `lele-docker` lessons that fill any gap.

## Explanation

| You need | Why | Where to learn it |
| --- | --- | --- |
| A Bash terminal on Linux, macOS, or Windows with WSL2 (Ubuntu) | Every lesson runs shell commands and scripts | [Terminal basics](https://github.com/lele4all/lele-docker/blob/main/01-containers/00-prerequisites/01-terminal-basics.md) |
| Git | You clone this repository and keep your exercise work in a branch | [Git lessons 2–6](https://github.com/lele4all/lele-docker/blob/main/01-containers/00-prerequisites/README.md) |
| Docker | The Moto fallback emulator runs Lambda functions in containers; later topics build container images | [Install Docker](https://github.com/lele4all/lele-docker/blob/main/01-containers/00-prerequisites/07-install-docker.md) |
| About 2 GB of free disk and 4 GB of RAM | AWS Emulator, Python packages, and container images | — |

Two habits from `lele-docker` matter even more here:

- **Never commit secrets.** AWS access keys in a public repository are found by bots within minutes. Read
  [Git ignore and secrets](https://github.com/lele4all/lele-docker/blob/main/01-containers/00-prerequisites/06-git-ignore-and-secrets.md)
  again before level 03, where real accounts appear.
- **Clean up what you create.** On the emulator it saves memory; on real AWS it saves money.

## Example

```bash
bash --version | head -n 1
git --version
docker version --format '{{.Server.Version}}'
```

```text
GNU bash, version 5.3.9(1)-release (x86_64-pc-linux-gnu)
git version 2.56.1
29.4.2
```

Any recent version works. If `docker version` prints an error about the daemon, start Docker Desktop or the Docker service
first.

Clone this repository and work from its root folder in every lesson:

```bash
git clone https://github.com/lele4all/lele-aws.git
cd lele-aws
```

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--what-you-need).
