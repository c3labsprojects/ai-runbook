# AI Runbook

This repository contains a demo runbook and monitoring setup designed to showcase incident response, observability, and operational support skills for a Support Engineer role.  

---

## Clone This Repository
To clone this repo to your local machine:

```bash
git clone https://github.com/c3labsprojects/ai-runbook.git
cd ai-runbook

Getting Started

Follow the steps below to run the monitoring + incident response demo:
	1.	Start the environment:

docker compose up -d --build

	2.	Access the components:
	•	App: http://localhost:8000
	•	Prometheus: http://localhost:9090
	•	Grafana: http://localhost:3000 (login: admin/admin)
	•	Alertmanager: http://localhost:9093
	3.	Simulate an incident by editing docker-compose.yml:

environment:
  - ERROR_RATE=0.3
  - SLEEP_MS=800

Then rebuild:

	4.	View the alerts firing in Prometheus and dashboards in Grafana.
	5.	Resolve the incident by restoring healthy values:

environment:
  - ERROR_RATE=0.0
  - SLEEP_MS=0

 What This Demonstrates
	•	Golden signals (latency, errors, throughput)
	•	Prometheus alerting lifecycle (pending → firing → resolved)
	•	Grafana dashboards for real-time visibility
	•	Incident response workflow from detection to resolution

Contributing

Feel free to fork this repo and extend the runbooks with your own workflows.
