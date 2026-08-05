.PHONY: ping syntax check deploy verify

ping:
	ansible-playbook playbooks/ping.yml --ask-vault-pass

syntax:
	ansible-playbook site.yml --syntax-check --ask-vault-pass

check:
	ansible-playbook site.yml --check --diff --ask-vault-pass

deploy:
	ansible-playbook site.yml --ask-vault-pass

verify:
	ansible-playbook playbooks/verify.yml --ask-vault-pass
