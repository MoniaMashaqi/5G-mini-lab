# 5G-mini-lab

**A complete 5G standalone (SA) network on one computer, started with three commands.**

Real core network ([Open5GS](https://github.com/open5gs/open5gs)) + simulated base station and phone ([UERANSIM](https://github.com/aligungr/UERANSIM)), packaged in Docker and finished by an automatic **PASS / FAIL** connectivity test with a saved report.

![License](https://img.shields.io/badge/license-MIT-blue)
![Docker](https://img.shields.io/badge/docker-compose%20v2-2496ED?logo=docker&logoColor=white)
![5G](https://img.shields.io/badge/5G-SA-orange)

---

## Quick start

```bash
git clone https://github.com/MoniaMashaqi/5G-mini-lab
cd 5G-mini-lab && chmod +x setup.sh lab.sh
./setup.sh        # once: prepare the machine
./lab.sh all      # start the 5G network and test it
```

Expected end of the output:

```
RESULT: PASS
```

A time-stamped report and the logs of the gNB, UE, AMF, SMF and UPF are saved in `/lab_evidence`.

> `cd 5G-mini-lab && chmod +x setup.sh lab.sh` only enters the folder and makes the scripts executable.

## What it replaces

| | Manual procedure | This project |
|---|---|---|
| Commands typed | 18 + 1 web-interface step | 3 |
| Values to know | host IP, PLMN, SIM keys | none |
| Start order | by the user | waits for a measurable condition per stage |
| Verification | reading logs | PASS / FAIL |
| Evidence | copied by hand | report and logs saved |
| Clean restart | many commands | `./lab.sh down` |

## Commands

| Command | What it does |
|---|---|
| `./setup.sh` | Checks tools, clones the upstream project at a **pinned commit**, pulls and tags images, detects and writes the host IP |
| `./lab.sh up` | Starts the lab (5 stages, each waits for its condition) |
| `./lab.sh test` | 4 pings through `uesimtun0`, PASS only if none is lost, writes the report |
| `./lab.sh all` | `up` then `test` |
| `./lab.sh down` | Removes all containers so the next run starts clean |

### The five stages of `lab.sh up`

1. Network settings: IP forwarding on, firewall off
2. Core: 15 containers, waits until the database answers
3. Subscriber: inserts the SIM record from `subscriber.json` (upsert, safe to repeat)
4. Base station (gNB): waits for the NG Setup success message
5. Phone (UE): waits 10 s, starts the UE, waits for `uesimtun0`, restarts once if needed

## Requirements

- Linux machine (tested on Kali Linux in a VMware VM: 6 CPU cores, 8 GB RAM)
- Docker Engine (tested 28.5.2), Docker Compose v2 plugin (tested 2.40.3), git
- Internet access and about 10 GB free disk space (the images are large)

## Architecture

```
UE (phone) --radio (simulated)--> gNB --N2 (NGAP/SCTP)--> AMF
                                   |                       |
                                   |                      SMF --N4 (PFCP)--> UPF --N6 (NAT)--> Internet
                                   +------- N3 (GTP-U) ----------------------^
```

All 15 core containers, the gNB and the UE run on one Docker network (`172.22.0.0/24`). Only the radio link is simulated.

## Results

- 6 test runs: 5 successful, 1 failed and fixed (start-order race, see below).
- The phone registers, opens a PDU session, gets `192.168.100.2` and reaches the Internet through the 5G tunnel with 0% packet loss.
- Reference run: average round-trip time 14.5 ms.
- A Wireshark capture of 14,577 packets confirms NG Setup, registration and authentication, PFCP session creation, GTP-U tunnelling and NAT.

## Problems found and fixed

- **Start-order race:** the phone started before the gNB broadcast its system information and never registered. Fixed with a 10 s wait and one automatic retry.
- **Stale container state:** a leftover Docker network from an earlier session broke the ping. Fix: run `./lab.sh down` before starting again.

See [docs/troubleshooting.md](docs/troubleshooting.md) for all symptoms and remedies.

## Limitations

- **Simulated radio.** No real phone can attach and no radio performance is measured.
- **Small evidence base.** One VM, one phone, six runs. No reliability statistics are claimed.
- **Upstream images** are pulled under the tag `master`, so they can change (pinning by digest is future work).
- **Lab-grade security.** Public test keys, default web account, firewall disabled and forwarding enabled. Use on an isolated VM only. Restore the firewall with `sudo ufw enable`.

## Test network settings

| Setting | Value |
|---|---|
| PLMN (MCC/MNC), TAC | 001 / 01, 1 |
| Phone address pool | 192.168.100.0/24 |
| Test IMSI | 001011234567895 |
| Key K / OP | public test values of the upstream project (not secrets) |

## Future work

1. Failure experiments (wrong K or PLMN) captured with Wireshark
2. Repeated clean runs on several machines and distributions
3. Several simulated phones and throughput tests with iperf3
4. Image versions pinned by digest
5. Network slices and policies
6. A real radio with an SDR and a programmable SIM (separate project)

## Report

Full paper: *A Three-Command 5G Standalone Virtual Lab: Automated Deployment and Packet-Level Validation of Open5GS and UERANSIM in Docker* ([PDF](docs/5G_LAB_Monia_Mashaqi.pdf)).

## Credits and licenses

This project only wraps the work of others, it does not modify it:

- [Open5GS](https://github.com/open5gs/open5gs), Sukchan Lee
- [UERANSIM](https://github.com/aligungr/UERANSIM), Ali Güngör
- [docker_open5gs](https://github.com/herlesupreeth/docker_open5gs), Supreeth Herle (pinned commit `ff41a30`)

Each of these projects has its own license; please read them in their repositories. The scripts of this repository are released under the [MIT License](LICENSE).

## Author

Monia Mashaqi, Department of Cybersecurity, An-Najah National University.
Course: Networks and Systems Administration. Supervisor: Dr. Jehad Hamamreh.

If you use this project, please cite it (see [CITATION.cff](CITATION.cff)).
