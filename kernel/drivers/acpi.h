#ifndef RBOS_DRIVERS_ACPI_H
#define RBOS_DRIVERS_ACPI_H

#include <stdint.h>

int acpi_init(void);
int acpi_selftest(void);
int acpi_ready(void);
int acpi_s5_found(void);
void acpi_poweroff(void);

#endif
