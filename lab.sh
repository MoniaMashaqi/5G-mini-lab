#!/usr/bin/env bash
# lab.sh - 5G mini lab: up | test | down | all
cd "$(dirname "$0")/docker_open5gs" || { echo "Run ./setup.sh first"; exit 1; }
set -a; source .env; set +a

IMSI="${UE1_IMSI}"
EVID=~/lab_evidence
mkdir -p "$EVID"

say() { echo -e "\n== $* =="; }

wait_for() {
  local desc="$1" secs="$2"; shift 2
  for ((i=0; i<secs; i++)); do
    if "$@" >/dev/null 2>&1; then echo "[OK]   $desc"; return 0; fi
    sleep 1
  done
  echo "[FAIL] $desc"; return 1
}

up() {
  say "1/5 Network settings"
  sudo sysctl -w net.ipv4.ip_forward=1 >/dev/null
  command -v ufw >/dev/null && sudo ufw disable >/dev/null 2>&1

  say "2/5 Starting 5G Core"
  docker compose -f sa-deploy.yaml up -d >/dev/null 2>&1
  wait_for "MongoDB ready" 60 docker exec mongo mongosh --quiet --eval "db.runCommand({ping:1})" || return 1
  sleep 5

  say "3/5 Registering subscriber $IMSI"
  SUB=$(cat ../subscriber.json)
  docker exec mongo mongosh open5gs --quiet --eval \
    "db.subscribers.replaceOne({imsi:'$IMSI'}, EJSON.parse('$SUB'), {upsert:true})" >/dev/null \
    && echo "[OK]   subscriber saved"

  say "4/5 Starting gNB (tower)"
  docker compose -f nr-gnb.yaml up -d >/dev/null 2>&1
  wait_for "gNB connected to AMF (NG Setup)" 40 bash -c "docker logs nr_gnb 2>&1 | grep -Eiq 'setup.*success'" || return 1

  say "5/5 Starting UE (phone)"
  sleep 10   # let the gNB start broadcasting
  docker compose -f nr-ue.yaml up -d >/dev/null 2>&1
  wait_for "UE got tunnel interface uesimtun0" 25 docker exec nr_ue ip addr show uesimtun0 || {
    echo "[RETRY] restarting UE"; docker restart nr_ue >/dev/null
    wait_for "UE got tunnel interface uesimtun0 (retry)" 40 docker exec nr_ue ip addr show uesimtun0
  }
}

test_lab() {
  say "Connectivity test through the 5G tunnel"
  UEIP=$(docker exec nr_ue ip -4 addr show uesimtun0 2>/dev/null | awk '/inet /{print $2}')
  echo "UE IP: ${UEIP:-none}"
  OUT=$(docker exec nr_ue ping -I uesimtun0 -c 4 google.com 2>&1)
  echo "$OUT" | tail -3
  if echo "$OUT" | grep -Eq '(^|, )0% packet loss'; then RESULT=PASS; else RESULT=FAIL; fi

  REPORT="$EVID/report_$(date +%F_%H-%M-%S).txt"
  {
    echo "5G Mini Lab Report - $(date)"
    echo "IMSI: $IMSI | PLMN: $MCC-$MNC"
    echo "UE IP: ${UEIP:-none}"
    echo "RESULT: $RESULT"
    echo "$OUT" | tail -3
  } > "$REPORT"
  for c in nr_gnb nr_ue amf smf upf; do docker logs $c > "$EVID/$c.log" 2>&1; done

  echo -e "\n>>> RESULT: $RESULT  (report: $REPORT)"
}

down() {
  for f in nr-ue nr-gnb sa-deploy; do docker compose -f $f.yaml down >/dev/null 2>&1; done
  echo "Lab stopped"
}

case "${1:-}" in
  up)   up ;;
  test) test_lab ;;
  down) down ;;
  all)  up && test_lab ;;
  *)    echo "Usage: ./lab.sh {up|test|down|all}" ;;
esac
