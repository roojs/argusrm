#ifndef ARGUS_CONTROLLER_CREDENTIAL_H
#define ARGUS_CONTROLLER_CREDENTIAL_H

#include <stdint.h>

/* Current-user DPAPI blob in HKCU\Software\roojs\ArgusController\credentials.
 * Value name is the server name. 0 is success. A missing value loads as "".
 */
uint32_t argus_controller_credential_load(const char *name, char **json);
uint32_t argus_controller_credential_store(const char *name, const char *json);
uint32_t argus_controller_credential_clear(const char *name);

#endif
