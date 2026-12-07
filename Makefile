.PHONY: sim-test iso run-headless run clean

sim-test:
	for f in sim/tests/*.rb; do rb test "$$f" || exit 1; done

iso:
	@echo "Tier 2 bare-metal ISO build not yet populated." && exit 1

run-headless: iso
	qemu-system-x86_64 -cdrom rbos.iso -serial stdio -display none -no-reboot

run: iso
	qemu-system-x86_64 -cdrom rbos.iso

clean:
	rm -f rbos.iso *.bin
