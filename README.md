# 5G Mini Lab: a 5G network in three commands

Runs a complete 5G network (Open5GS core + UERANSIM gNB and UE) in Docker
and tests it automatically. Tested on Kali Linux (VMware, 8 GB RAM).

## Use
    git clone https://github.com/MoniaMashaqi/5G-mini-lab
    cd 5G-mini-lab
    chmod +x setup.sh lab.sh
    ./setup.sh      # once
    ./lab.sh all    # start and test (prints PASS or FAIL)

Stop with ./lab.sh down

## Needs
Linux, Docker with Compose v2, git, about 10 GB free disk, Internet.

## Credits
Open5GS, UERANSIM, and docker_open5gs by Supreeth Herle.

Tip: if you ran the lab before on this machine, run 
./lab.sh down first.
