/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * Probe ''Route.dns_lookup'' the same way ''Offering.has_argusrm_dns''
 * does. No server process required.
 *
 * Run: ''ninja -C build server/argusrm-dns-lookup && build/server/argusrm-dns-lookup''
 */

const string DNS_NAME = "argusrm-server.lan";

public static int main(string[] args)
{
	var route = new Argus.Shared.Net.Route();
	var gateway = route.gateway();
	GLib.print("gateway %s\n", gateway == "" ? "(none)" : gateway);
	var addrs = OLLMrpc.Transport.TcpListen.ifaces();
	GLib.print("publish addresses %s\n", string.joinv(" ", addrs));
	var ready = false;
	foreach (var addr in addrs) {
		var ok = route.dns_lookup(DNS_NAME, addr);
		GLib.print("dns_lookup(%s, %s) %s\n",
			DNS_NAME, addr, ok ? "true" : "false");
		if (ok) {
			ready = true;
		}
	}
	GLib.print("has_argusrm_dns %s\n", ready ? "true" : "false");
	return ready ? 0 : 1;
}