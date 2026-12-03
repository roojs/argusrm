# Windows registration

What a new Windows machine shows, from an empty computer through to a machine the server has accepted.

While the machine has no server registered, the tray listens the whole time. It does not open a window by itself. A left click opens the listening window.

A PIN broadcast raises a Windows notification and sets the tray to **Not registered — need pin registration**. Clicking the notification or the tray icon opens the PIN window, until that broadcast stops. A bulk broadcast enrolls the machine on its own. A notification then says the bulk registration is pending, and the tray summary changes to waiting for approval.

## A new machine

Nothing from Argus is installed. There is no tray icon, no service, and no certificate.

After the agent is installed, the service `argus-agent` (display name **Argus RM Agent**) is running and set to start automatically. The tray starts with it. The Start menu has **Argus RM → Argus Agent**, which opens the same tray program. A second copy of the tray exits, so the icon appears once.

Install does not register the machine. There is still no certificate.

## The tray

Listening starts as soon as the agent is installed. The tray icon is the usual Argus bird. The hover text is **Not registered — listening for server broadcast**.

```
┌──────────────────────────────────────────────┐
│                                    10:41     │
│                                              │
│                              ( bird )        │
│     Not registered — listening for           │
│     server broadcast                         │
└──────────────────────────────────────────────┘
```

A left click opens the registration window. A right click opens the menu. The menu has no **Register** line, because the click already opens that window.

```
┌──────────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                            │   grey
│ Not registered — listening for server broadcast  │   grey
├──────────────────────────────────────────────────┤
│ Restart Agent                                    │
└──────────────────────────────────────────────────┘
```

The version on the first line is the version compiled into the tray. The hover text is always the same sentence as the grey line in this menu.

The service has no saved server, so it does not dial one. It stays up and keeps listening for a broadcast for as long as the machine is not registered. That listen is a negligible overhead. It does not spin the CPU. Closing the registration window leaves the icon in the tray. The next left click opens the window again. Listening continues with the window closed.

### A PIN broadcast

Hearing a PIN does not open the window. A standard Windows notification appears at the bottom right.

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent                               │
│                                              │
│ Enter the registration PIN.                  │
└──────────────────────────────────────────────┘
```

While that broadcast is still open, the hover text and the grey menu line are **Not registered — need pin registration**.

```
┌──────────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                            │   grey
│ Not registered — need pin registration           │   grey
├──────────────────────────────────────────────────┤
│ Restart Agent                                    │
└──────────────────────────────────────────────────┘
```

Dismissing the notification leaves the tray on that line. Clicking the notification, or clicking the tray icon, opens the PIN window. Closing that window does not clear the line. It stays until the broadcast stops, and then the tray goes back to **Not registered — listening for server broadcast**. A click after that opens the listening window again.

### A bulk broadcast

Hearing bulk registration enrolls this machine without asking for a number. The PIN window stays closed. When the server has accepted the request into the waiting list, a notification appears.

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent                               │
│                                              │
│ Bulk registration pending                    │
└──────────────────────────────────────────────┘
```

The hover text and the grey menu line change to **Not registered — waiting for approval**.

```
┌──────────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                            │   grey
│ Not registered — waiting for approval            │   grey
├──────────────────────────────────────────────────┤
│ Restart Agent                                    │
└──────────────────────────────────────────────────┘
```

The tray stays on that line until the controller accepts or rejects the machine. Accept connects it. Reject puts it back to **Not registered — listening for server broadcast**.

## Listening for a server

The window listens for the server’s registration broadcast. It does not mention the controller, and it does not show a command to type on the server. The close button stops the search.

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent                            ✕  │
│                                              │
│                Disconnected                  │
│                                              │
│  (timer) Listening for server broadcast (i)  │
│                                              │
│                                              │
│              [ Manual connect ]              │
└──────────────────────────────────────────────┘
```

**Disconnected** is the large line. Under it, a timer icon sits beside **Listening for server broadcast**, and the information icon is on that same line. Hovering the information icon says: “Turn on registration broadcast on the server.” **Manual connect** is the only button, along the bottom.

## On the controller

The Windows window does not show this number. Someone opens registration on the controller, and the Windows machine hears the broadcast.

One way is on the server, as root:

```
$ sudo argusrm-controller-cli
Connecting to the local Argus Remote Manager server...
Registration PIN: 482913
Registration is open for 60 seconds. Press Ctrl+C to close it early.
Broadcast on:
192.0.2.10
On a remote terminal you can use:
sudo argusrm-agent --server 203.0.113.10 --pin 482913
```

That command opens registration for one machine, for sixty seconds, and publishes the server on the local network. The address in the last line is the server’s public IPv4 address. The Windows window does not use that shell command. It hears the broadcast, or the person types an address.

The other way is in the controller, on **Agent / Controller registration**. **Add agent** opens one registration. **Bulk registration** stays open for many machines. That list is further down.

**Add agent** shows the number, a countdown, and a close button:

```
┌──────────────────────────────────────────────┐
│                                           ✕  │
│                                              │
│                  482913                      │
│                                              │
│                 ( timer )                    │
│              47 seconds left                 │
│                                              │
└──────────────────────────────────────────────┘
```

The countdown runs for sixty seconds. Closing the dialog closes that registration. A wrong number sets a small note under the countdown to “number rejected”.

While this number is open, a Windows machine that is still listening shows the notification above. The PIN window does not open by itself. It opens when that notification is clicked.

### The six digits

```
┌──────────────────────────────────────────────┐
│ Connect to management server 0.1.xx       ✕  │
│                                              │
│     Enter registration PIN for 192.0.2.10    │
│                                              │
│     ┌────────────────────────────────┐       │
│     │            482913              │       │
│     └────────────────────────────────┘       │
│                                              │
│  Management server found at 192.0.2.10.      │
│  Enter the six-digit PIN.                    │
└──────────────────────────────────────────────┘
```

The heading names the host the broadcast returned. The entry takes six digits. The placeholder is `000000`. After the sixth digit, registration starts on its own. Enter does the same.

```
┌──────────────────────────────────────────────┐
│ Connect to management server 0.1.xx       ✕  │
│                                              │
│     Enter registration PIN for 192.0.2.10    │
│                                              │
│     ┌────────────────────────────────┐       │
│     │            482913              │       │
│     └────────────────────────────────┘       │
│                                              │
│         Registering with 192.0.2.10…         │
└──────────────────────────────────────────────┘
```

The tray sends the six digits and the host to the service. The service sends them to the registration port, with this machine’s name and the family `windows`.

### What the server does with the number

A matching PIN is accepted at once. The server signs the machine’s certificate, stores the machine as a live agent, clears the PIN, and stops the broadcast. One number registers one machine.

On the server terminal:

```
Registration PIN has been used.
```

The controller dialog closes. The firewall allow list is updated, and the download listener is started.

The Windows window then counts down and closes.

```
┌──────────────────────────────────────────────┐
│ Connect to management server 0.1.xx       ✕  │
│                                              │
│  Registration succeeded. This window will    │
│  close in 10 seconds.                        │
│                                              │
└──────────────────────────────────────────────┘
```

The sentence counts down to one second, then the window closes. The service stores the certificate and connects to the management server. The tray hover text becomes **Connected to management server**, and the connect balloon below appears.

A wrong number, a number typed after the sixty seconds, or a closed registration comes back as:

```
The management server rejected the request.
```

The PIN entry stays open. On the controller dialog the note says “number rejected”. On the server log the line is “number rejected”, or “number rejected because registration is closed” when no number is open.

## An address typed by hand

**Manual connect** hides that button and shows an entry and **Connect**.

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent                            ✕  │
│                                              │
│                Disconnected                  │
│                                              │
│  (timer) Listening for server broadcast (i)  │
│                                              │
│     ┌────────────────────────────────┐       │
│     │      192.0.2.10                │       │
│     └────────────────────────────────┘       │
│                                              │
│               [ Connect ]                    │
└──────────────────────────────────────────────┘
```

An empty entry says “Enter an IP address or domain”. A bad port says “Bad address”. A usable address is checked every twenty seconds.

```
Connecting to 192.0.2.10…
```

Until the registration port answers, the line is:

```
192.0.2.10 is not active
```

When it answers, the window shows the same six-digit step as the broadcast path: “Management server found at 192.0.2.10. Enter the six-digit PIN.” The rest is the same number, the same immediate accept, and the same ten-second close.

A host may include a port, as `192.0.2.10:1234`. Without a port, the registration port is used.

## Bulk registration on the controller

**Bulk registration** on the controller is the broadcast the Windows tray joins by itself. The machine does not type a PIN. It waits on this list until someone presses **Accept** or **Reject**.

On **Agent / Controller registration**, the current list has three buttons on the right.

```
┌──────────────────────────────────────────────────────────┐
│ Agent / Controller registration                          │
│                                                          │
│  Current                                                 │
│                                                          │
│                        [ Agent ] [ Controller ]          │
│                        [ Bulk registration ]             │
│                                                          │
│              No machines                                 │
│              Register a machine to see it here.          │
└──────────────────────────────────────────────────────────┘
```

**Bulk registration** opens provisional registration and switches to **Pending**. **Agent** and **Controller** go inactive. **Bulk registration** itself is hidden while this is open. **Stop bulk registration** is the way back.

```
┌──────────────────────────────────────────────────────────┐
│ Agent / Controller registration                          │
│                                                          │
│  Pending                                                 │
│                                                          │
│  [ Stop bulk registration ]                              │
│                                                          │
│  ┌──────────────────────────────┐  [ Select all ]       │
│  │ Search                       │                        │
│  └──────────────────────────────┘                        │
│                                                          │
│              No machines                                 │
│                                                          │
│  [ Reject ]                              [ Accept ]      │
└──────────────────────────────────────────────────────────┘
```

A machine that enrolls in this mode appears as a row: its address, and its name when it sent one. The row starts unticked. **Select all** ticks every row the search is showing, and the button becomes **Select none** once they are all ticked. A row that arrives after that stays unticked.

```
┌──────────────────────────────────────────────────────────┐
│  [ Stop bulk registration ]                              │
│                                                          │
│  ┌──────────────────────────────┐  [ Select all ]       │
│  │ Search                       │                        │
│  └──────────────────────────────┘                        │
│                                                          │
│   [ ]   192.0.2.50    DESKTOP-1                          │
│   [x]   192.0.2.51    DESKTOP-2                          │
│                                                          │
│  [ Reject ]                              [ Accept ]      │
└──────────────────────────────────────────────────────────┘
```

**Accept** starts the final step for each ticked row. The tick is cleared and that row cannot be ticked again. The tick column grows wider and becomes the status. Until the agent finishes connecting, the status is **pending agent completion**.

```
┌──────────────────────────────────────────────────────────┐
│  pending agent      192.0.2.51    DESKTOP-2              │
│  completion                                              │
│                                                          │
│   [ ]               192.0.2.50    DESKTOP-1              │
│                                                          │
│  [ Reject ]                              [ Accept ]      │
└──────────────────────────────────────────────────────────┘
```

**Reject** still drops ticked rows, and it does not apply to a row already in **pending agent completion**. With nothing ticked, both buttons do nothing.

When the agent connects, the row leaves this list and the machine is live. The firewall allow list is updated then.

If the agent does not complete the connection, the status changes to **failed** and stays there. A later registration from that same machine, while this flow is still open, is accepted on its own. It does not come back as a row that has to be ticked again. The status returns to **pending agent completion** for that new attempt.

**Stop bulk registration** closes the provisional opening. Rows already waiting stay on the list until they are accepted or rejected. When the list is empty and bulk is stopped, **Pending** hides and the page returns to **Current**.

If the controller cannot reach the server, bulk shows:

```
┌──────────────────────────────────────────────┐
│ Argus Remote Manager 0.1.xx               ✕  │
│                                              │
│        Could not start bulk registration     │
│                                              │
│     The server connection is not open.       │
│                                              │
│                   [ OK ]                     │
└──────────────────────────────────────────────┘
```

A failure from the server uses the same heading and the server’s sentence as the body. Stopping bulk while the connection is down leaves a toast: “The server connection is not open.”

On the Windows machine, that wait is the notification **Bulk registration pending** and the tray line **Not registered — waiting for approval**.

## The icon after the machine is accepted

Hover text: **Connected to management server**.

Left click:

```
┌──────────────────────────────────────────────┐
│ Argus Remote Management Agent 0.1.xx      ✕  │
│                                              │
│           Argus agent is running             │
│                                              │
│      Connected to management server.         │
│                                              │
│                [ Restart ]                   │
└──────────────────────────────────────────────┘
```

There is no **Register** button. The link is up.

Right click:

```
┌──────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                │   grey
│ Connected to management server       │   grey
├──────────────────────────────────────┤
│ Restart Agent                        │
└──────────────────────────────────────┘
```

**Register…** is absent for the same reason.

When the link comes up, including this first time, a balloon appears at the bottom right.

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent                               │
│                                              │
│ Connected to management server               │
└──────────────────────────────────────────────┘
```

When the link drops, a balloon says **Disconnected**. The hover text still changes either way.

If the link comes up and drops more than twice within one hour, those two balloons stay off for the next 24 hours. The tray keeps updating its hover text and menu line. After 24 hours the balloons are allowed again.

## An existing machine starts

A machine that already has a certificate starts in the same state as a dropped link. The service and the tray come up. No window opens. The hover text is **Disconnected**, and the menu is **Restart Agent** and **Reset registration**.

It then connects in the tray. No window opens on its own. The hover text and the grey menu line change to **Connecting**.

```
┌──────────────────────────────────────────────┐
│                                    10:41     │
│                                              │
│                              ( bird )        │
│                            Connecting        │
└──────────────────────────────────────────────┘
```

```
┌──────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                │   grey
│ Connecting                           │   grey
├──────────────────────────────────────┤
│ Restart Agent                        │
│ Reset registration                   │
└──────────────────────────────────────┘
```

A left click while the line is **Connecting**, or while a restart is in progress, opens the connecting window. It names the server it is calling and counts down the attempt.

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent                            ✕  │
│                                              │
│                 Connecting                   │
│                                              │
│     Trying to connect to 192.0.2.10          │
│                                              │
│              Trying for 8 seconds            │
│                                              │
└──────────────────────────────────────────────┘
```

When the server answers, the window says it is connected and closes on its own shortly after. The hover text becomes **Connected to management server** and the connect balloon appears, unless those balloons are in their 24-hour quiet period.

If the attempt ends without a connection, this same window becomes the not-connected window below. The tray goes back to **Disconnected** and keeps trying. It does not open the listening window, and it does not ask for a PIN.

## The link drops

A boot of a registered machine begins here, then moves to **Connecting** in the tray. After that, a drop returns here.

The service keeps the certificate and tries the server again. The hover text becomes **Disconnected**, unless the service has a more specific sentence. That sentence is then both the hover text and the body of the window. The **Disconnected** balloon appears unless the up-and-down balloons are in their 24-hour quiet period. A drop does not offer registration again.

Left click:

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent                            ✕  │
│                                              │
│        The agent is not connected            │
│                                              │
│               Disconnected                   │
│                                              │
│  Use the menu to reset registration if you   │
│  need to.                                    │
│                                              │
│                [ Restart ]                   │
└──────────────────────────────────────────────┘
```

**Restart** restarts the service. Resetting the registration stays on the menu. The hint under **Disconnected** points there.

Right click:

```
┌──────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                │   grey
│ Disconnected                         │   grey
├──────────────────────────────────────┤
│ Restart Agent                        │
│ Reset registration                   │
└──────────────────────────────────────┘
```

**Reset registration** clears the saved certificate and puts the machine back to listening. The hover text and the grey line become **Not registered — listening for server broadcast**. A left click then opens the listening window. The listen stays up, at the same negligible cost as on a new machine.

A server that refuses the certificate deletes it and lands in that same listening state. The next left click opens the listening window.

A server that does not answer leaves the certificate in place. The tray stays on **Disconnected**. **Reset registration** is the way back to listening. **Restart Agent** only restarts the service.

## The versions differ

The hover text is `The server is 0.1.80. This client is 0.1.84.` The link is down, and **Register** is withheld. Restarting is the way to pick up a newer agent. **Retry** asks the current one to call the server again.

Left click:

```
┌──────────────────────────────────────────────┐
│ Argus Remote Management Agent 0.1.xx      ✕  │
│                                              │
│        Argus agent is not connected          │
│                                              │
│  The server is 0.1.80. This client is        │
│  0.1.84.                                     │
│                                              │
│         [ Restart ]         [ Retry ]        │
└──────────────────────────────────────────────┘
```

Right click has **Restart Agent** and no **Register…**.

**Retry** leaves the window open and changes it to:

```
┌──────────────────────────────────────────────┐
│ Argus Remote Management Agent 0.1.xx      ✕  │
│                                              │
│          Trying the server again.            │
│                                              │
└──────────────────────────────────────────────┘
```

When the attempt settles, the buttons hide and the window closes after four seconds. The heading is one of these:

```
The agent is connected.
Connected to the management server.
```

```
The versions still differ.
The server is 0.1.80. This client is 0.1.84.
```

```
The agent is not connected.
Disconnected
```

If the tray cannot ask the service to retry:

```
Could not try the server again.
```

The body is the error. The buttons hide, and the window closes after four seconds.

## Restart

**Restart** on the window, and **Restart Agent** on the menu, ask Windows for administrator access and run the tray program with `--restart`.

While that is in progress the hover text is **Restarting agent…**. The menu line is grey. The menu’s **Restart Agent** is grey. A left click opens the connecting window: it names the server and counts down the attempt. When the link comes up, that window says it is connected and closes on its own shortly after. If the attempt ends with no link, the window becomes **The agent is not connected**.

Administrator access refused:

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent                            ✕  │
│                                              │
│          Could not restart service           │
│                                              │
│   I need administrator privileges to do      │
│   that.                                      │
│                                              │
│                   [ OK ]                     │
└──────────────────────────────────────────────┘
```

Any other failure to start the elevated program uses the heading **Could not restart the Argus agent service** and the body `Error N.`

When the elevated program exits, a balloon confirms success:

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent                               │
│                                              │
│ The agent service has been restarted.        │
└──────────────────────────────────────────────┘
```

A failed exit opens the same failure window. Exit code 5 uses the same two lines, **Could not restart service** and **I need administrator privileges to do that.** Exit code 1060 says “The Argus agent service is not installed.” Any other code says `Restart exited with code N.`

## Remote control

This is separate from registration. While an administrator is controlling the desktop, the hover text is **Remote control active**, and a balloon says:

```
┌──────────────────────────────────────────────┐
│ Remote control active                        │
│                                              │
│ An administrator is controlling your         │
│ desktop. Right-click the Argus icon to       │
│ disconnect.                                  │
└──────────────────────────────────────────────┘
```

The left-click window gains **Disconnect remote control**. The right-click menu gains the same line above **Restart Agent**. Either one ends the control session. The hover text returns to the connection sentence.

## Other sentences on the connect window

| What happened | What the window says |
| --- | --- |
| Broadcast heard nothing | No management server found |
| The broadcast had no server id | No server id |
| The six digits were sent with no server | No management server found |
| The service could not be asked | Could not reach the management server. |
| The server had no registration number open, or the digits were wrong | The management server rejected the request. |
| The server answered that this machine is already registered | This machine is already registered. |
| The stored certificate was refused | Not registered with the management server. |

“No management server found” stays on screen while the window keeps listening. The PIN entry is shown again after a refusal, so another six digits can be tried while the number is still open.
