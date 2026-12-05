# Troubleshooting

Problems met while building and testing the lab, with their remedies.

| Symptom | Likely cause | Remedy |
|---|---|---|
| `[FAIL] Missing: docker compose` | Compose v2 not installed | Install the Compose v2 plugin, then repeat `./setup.sh` |
| `Docker not running` (or no permission) | Service stopped, or user not in the `docker` group | Start Docker; run as root or add the user to the `docker` group and log in again |
| `Permission denied: ./setup.sh` | Scripts not executable | `chmod +x setup.sh lab.sh` |
| `[FAIL] UE got tunnel interface` (stage 5) | Phone started before the base station was ready | The script retries once; otherwise `docker restart nr_ue` |
| All `[OK]` but ping shows `Destination Host Unreachable` | Leftover containers or network of an earlier session | `./lab.sh down`, then `./lab.sh all` |

## Details

### Phone does not register (start-order race)

Symptom in `docker logs nr_ue`:

```
[nas] [error] PLMN selection failure, no cells in coverage
[rrc] [warning] Acceptable cell selection failed in [1] cells. [1] no SI
[nas] UE switches to state [MM-DEREGISTERED/LIMITED-SERVICE]
```

"No SI" means the simulated gNB had not yet broadcast its system information. `lab.sh` waits 10 s and restarts the UE once. Manual fix: `docker restart nr_ue`.

### Ping fails although every stage passed

Check the UPF:

```bash
docker exec upf ip neigh show     # look for: 172.22.0.1 dev eth0 FAILED
```

If the gateway shows `FAILED`, the Docker state is stale. Run `./lab.sh down` and start again. Always run `./lab.sh down` before starting on a machine that has already run the lab.

### Useful checks

```bash
docker compose -f sa-deploy.yaml ps          # 15 containers, all Up
docker logs amf                              # look for: gNB-N2 accepted
docker logs nr_ue                            # look for: Initial Registration is successful
docker exec nr_ue ip addr show uesimtun0     # expect 192.168.100.2
```

### Restoring the firewall

The lab disables the firewall. On an isolated VM this is acceptable; to restore it: `sudo ufw enable`.
