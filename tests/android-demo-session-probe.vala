// Standalone probe for the Android ocrpc session API. No transport is opened.
internal class DemoSessionProbe : OLLMrpc.Client.SocketSession
{
	public DemoSessionProbe()
	{
		base("", "", "");
	}

	public override async bool connect(OLLMrpc.Request hello_request, OLLMrpc.ClientBoot? boot = null)
	{
		this.connected = hello_request.method == "RPC-Daemon.hello";
		return this.connected;
	}

	public override async OLLMrpc.Response call(OLLMrpc.Request request) throws GLib.Error
	{
		GLib.Idle.add(() => {
			this.call.callback();
			return GLib.Source.REMOVE;
		});
		yield;

		if (!this.connected) {
			throw new OLLMrpc.RpcErrorCode.NOT_CONNECTED("The probe is disconnected.");
		}
		if (request.method != "probe.echo") {
			throw new OLLMrpc.RpcErrorCode.METHOD_NOT_FOUND("No local probe handler for " + request.method);
		}
		var response = new OLLMrpc.Response();
		response.id = request.id;
		response.retval = OLLMrpc.val("s", request.args.get(0).get_string());
		return response;
	}

	public override void disconnect()
	{
		this.connected = false;
	}
}

private async void run_probe() throws GLib.Error
{
	// Match the Android controller's declared app.rpc type at the call site.
	OLLMrpc.Client.SocketSession rpc = new DemoSessionProbe();
	var hello = new OLLMrpc.Request();
	hello.method = "RPC-Daemon.hello";
	var opened = yield rpc.connect(hello);
	assert(opened && rpc.connected);

	var request = new OLLMrpc.Request();
	request.id = 42;
	request.method = "probe.echo";
	request.args = OLLMrpc.args("s", "local demo");
	var reply = yield rpc.call(request);
	assert(reply.id == request.id);
	assert(reply.retval.get_string() == "local demo");

	var unsupported = new OLLMrpc.Request();
	unsupported.method = "probe.unsupported";
	try {
		yield rpc.call(unsupported);
		assert_not_reached();
	} catch (OLLMrpc.RpcErrorCode.METHOD_NOT_FOUND e) {
	}

	rpc.disconnect();
	assert(!rpc.connected);
	try {
		yield rpc.call(request);
		assert_not_reached();
	} catch (OLLMrpc.RpcErrorCode.NOT_CONNECTED e) {
	}
}

private int main()
{
	var loop = new GLib.MainLoop();
	var status = 1;
	GLib.Idle.add(() => {
		run_probe.begin((obj, res) => {
			try {
				run_probe.end(res);
				GLib.print("PASS: local RPC reply, unsupported method, and disconnect\n");
				status = 0;
			} catch (GLib.Error e) {
				GLib.printerr("FAIL: %s\n", e.message);
			}
			loop.quit();
		});
		return GLib.Source.REMOVE;
	});
	loop.run();
	return status;
}
