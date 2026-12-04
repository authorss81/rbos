#ifndef RBOS_DRIVERS_ACPI_H
#define RBOS_DRIVERS_ACPI_H

#include <stdint.h>

int acpi_init(void);
int acpi_selftest(void);
int acpi_ready(void);
void acpi_poweroff(void);

#endif
