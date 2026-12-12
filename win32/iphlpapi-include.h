/* Include order for the IP Helper binding. No program logic.
 *
 * iptypes.h declares IP_ADAPTER_ADDRESSES only when
 * _WINSOCK2API_ is already set, and its include guard
 * will not declare that type on a later include.
 * winsock2.h must come before iphlpapi.h.
 */
#ifndef ARGUS_IPHLPAPI_INCLUDE_H
#define ARGUS_IPHLPAPI_INCLUDE_H

#include <winsock2.h>
#include <ws2tcpip.h>
#include <iphlpapi.h>

#endif
