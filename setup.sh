#!/bin/bash

# --- ૧. સિસ્ટમ અપડેટ અને જરૂરી યુઝર્સ બનાવવા ---
sudo apt update -y
sudo groupadd --system prometheus
sudo useradd -s /sbin/nologin --system -g prometheus prometheus
sudo useradd -rs /sbin/nologin node_exporter

# --- ૨. Prometheus ડાઉનલોડ અને ઇન્સ્ટોલ કરવું ---
wget https://github.com/prometheus/prometheus/releases/download/v2.37.0/prometheus-2.37.0.linux-amd64.tar.gz
tar xvf prometheus-2.37.0.linux-amd64.tar.gz
sudo mv prometheus-2.37.0.linux-amd64/prometheus prometheus-2.37.0.linux-amd64/promtool /usr/local/bin/
sudo mkdir -p /etc/prometheus /var/lib/prometheus
sudo mv prometheus-2.37.0.linux-amd64/consoles prometheus-2.37.0.linux-amd64/console_libraries /etc/prometheus/

# --- ૩. Node Exporter ઇન્સ્ટોલ કરવું ---
wget https://github.com/prometheus/node_exporter/releases/download/v1.3.1/node_exporter-1.3.1.linux-amd64.tar.gz
tar xvf node_exporter-1.3.1.linux-amd64.tar.gz
sudo mv node_exporter-1.3.1.linux-amd64/node_exporter /usr/local/bin/

# --- ૪. કોન્ફિગરેશન ફાઈલ (prometheus.yml) બનાવવી ---
cat <<EOF | sudo tee /etc/prometheus/prometheus.yml
global:
  scrape_interval: 15s

scrape_configs:
  - job_name: "prometheus"
    static_configs:
      - targets: ["localhost:9090"]

  - job_name: "node_exporter"
    static_configs:
      - targets: ["localhost:9100"]
EOF

# --- ૫. Prometheus Service ફાઈલ બનાવવી ---
cat <<EOF | sudo tee /etc/systemd/system/prometheus.service
[Unit]
Description=Prometheus
Wants=network-online.target
After=network-online.target

[Service]
User=prometheus
Group=prometheus
Restart=always
Type=simple
ExecStart=/usr/local/bin/prometheus \
    --config.file=/etc/prometheus/prometheus.yml \
    --storage.tsdb.path=/var/lib/prometheus/ \
    --web.console.templates=/etc/prometheus/consoles \
    --web.console.libraries=/etc/prometheus/console_libraries \
    --web.listen-address=0.0.0.0:9090

[Install]
WantedBy=multi-user.target
EOF

# --- ૬. Node Exporter Service ફાઈલ બનાવવી ---
cat <<EOF | sudo tee /etc/systemd/system/node_exporter.service
[Unit]
Description=Node Exporter
After=network.target

[Service]
User=node_exporter
Group=node_exporter
Type=simple
ExecStart=/usr/local/bin/node_exporter

[Install]
WantedBy=multi-user.target
EOF

# --- ૭. પરમિશન સેટ કરવી અને સર્વિસ શરૂ કરવી ---
sudo chown -R prometheus:prometheus /etc/prometheus /var/lib/prometheus
sudo systemctl daemon-reload
sudo systemctl enable --now prometheus
sudo systemctl enable --now node_exporter

echo "------------------------------------------------"
echo "ઇન્સ્ટોલેશન પૂરું થયું!"
echo "Prometheus: http://$(curl -s ifconfig.me):9090"
echo "------------------------------------------------"
