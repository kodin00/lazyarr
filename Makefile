.PHONY: help tf-init tf-plan tf-apply tf-destroy galaxy deploy host lxc verify vault-edit

help:
	@echo "LazyArr IaC Commands:"
	@echo "  make tf-init     - Initialize Terraform (bpg/proxmox)"
	@echo "  make tf-plan     - Preview LXC creation on Proxmox"
	@echo "  make tf-apply    - Create the unprivileged Media LXC"
	@echo "  make galaxy      - Install pinned Ansible collections"
	@echo "  make deploy      - Run full Ansible pipeline (Proxmox host -> Media LXC -> Verify)"
	@echo "  make host        - Run Proxmox host setup only (NFS + iGPU + TUN passthrough)"
	@echo "  make lxc         - Run Media LXC deploy only (Docker + stack + Homepage + Traefik)"
	@echo "  make verify      - Run VPN leak test + Jellyfin iGPU verification"
	@echo "  make vault-edit  - Edit encrypted WireGuard & API key secrets"

tf-init:
	cd terraform && terraform init

tf-plan:
	cd terraform && terraform plan

tf-apply:
	cd terraform && terraform apply

tf-destroy:
	cd terraform && terraform destroy

galaxy:
	ansible-galaxy collection install -r ansible/requirements.yml

deploy:
	cd ansible && ansible-playbook playbooks/site.yml --ask-vault-pass

host:
	cd ansible && ansible-playbook playbooks/01-proxmox-host.yml --ask-vault-pass

lxc:
	cd ansible && ansible-playbook playbooks/02-media-lxc.yml --ask-vault-pass

verify:
	cd ansible && ansible-playbook playbooks/03-verify.yml --ask-vault-pass

vault-edit:
	ansible-vault edit ansible/inventory/group_vars/all/vault.yml
