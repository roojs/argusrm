# Windows registration

What a new Windows machine shows, from an empty computer through to a machine the server has accepted.

Each window and rule has a number, such as **2.8**. A bug that the program does not follow this file cites that number. It does not describe the window again.

Every dialog title includes the release number, as in **Argus RM Agent 0.1.xx**. That is how a build is recognized.

| | | |
| --- | --- | --- |
| **1** | A new machine | |
| **2.1** | Listening hover | |
| **2.2** | Listening menu | |
| **2.3** | How the broadcast check runs | |
| **2.4** | PIN notification | |
| **2.5** | PIN tray | |
| **2.6** | Bulk notification | |
| **2.7** | Waiting menu | |
| **2.8** | Waiting window | |
| **2.9** | Rejected | |
| **2.10** | Reject and register again | |
| **2.11** | Accepted | |
| **3** | Listening window | |
| **4.1** | Add agent | |
| **4.2** | Six digits | |
| **4.3** | Registering | |
| **4.4** | Registered, closing | |
| **5** | Manual connect | |
| **6.1** | Current list | |
| **6.2** | Pending, empty | |
| **6.3** | Pending rows | |
| **6.4** | After accept | |
| **6.5** | Bulk did not start | |
| **6.6** | One row for one machine | |
| **6.7** | Stop bulk registration | |
| **7.1** | Connected window | |
| **7.2** | Connected menu | |
| **7.3** | Connected balloon | |
| **8.1** | Connecting hover | |
| **8.2** | Connecting menu | |
| **8.3** | Connecting window | |
| **9.1** | Not connected | |
| **9.2** | Disconnected menu | |
| **10.1** | After reset, menu | |
| **10.2** | After reset, window | |
| **11.1** | Versions differ | |
| **11.2** | Retry | |
| **12.1** | Restart refused | |
| **12.2** | Service restarted | |
| **13** | Remote control | |
| **14** | Other sentences | |

While the machine has no server registered, the tray listens the whole time. It does not open a window by itself. A left click opens **3**.

A PIN broadcast raises a Windows notification and sets the tray to **Not registered — need pin registration**. Clicking the notification or the tray icon opens the PIN window, until that broadcast stops. A bulk broadcast enrolls the machine on its own. A notification then says the bulk registration is pending, and the tray summary changes to waiting for approval.

## 1. A new machine

Nothing from Argus is installed. There is no tray icon, no service, and no certificate.

After the agent is installed, the service `argus-agent` (display name **Argus RM Agent**) is running and set to start automatically. The tray starts with it. The Start menu has **Argus RM → Argus Agent**, which opens the same tray program. A second copy of the tray exits, so the icon appears once.

Install does not register the machine. There is still no certificate.

## 2. The tray

Listening starts as soon as the agent is installed. The tray icon is the usual Argus bird. The hover text is **Not registered — listening for server broadcast**.

**2.1**

```
┌──────────────────────────────────────────────┐
│                                    10:41     │
│                                              │
│                              ( bird )        │
│     Not registered — listening for           │
│     server broadcast                         │
└──────────────────────────────────────────────┘
```

A left click opens **3**. A right click opens the menu. The menu has no **Register** line, because the click already opens that window.

**2.2**

```
┌──────────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                            │   grey
│ Not registered — listening for server broadcast  │   grey
├──────────────────────────────────────────────────┤
│ Restart Agent                                    │
└──────────────────────────────────────────────────┘
```

The version on the first line is the version compiled into the tray. The hover text is always the same sentence as the grey line in this menu.

The service has no saved server, so it does not dial one. It stays up and keeps listening for a broadcast for as long as the machine is not registered. Closing the registration window leaves the icon in the tray. The next left click opens **3** again. Listening continues with the window closed.

**2.3** The check for a broadcast is no faster than every 500 milliseconds. Hearing a broadcast starts one registration attempt, and the check stops. It does not start another while that broadcast is still open. When the broadcast goes away, the check may hear the next one. While nothing has been heard, that check is started again, so a broadcast published later is heard. A restart while a request is waiting keeps that same request. It does not add a row.

### 2.4 A PIN broadcast

Hearing a PIN does not open the window. A standard Windows notification appears at the bottom right.

**2.4**

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                        │
│                                              │
│ Enter the registration PIN.                  │
└──────────────────────────────────────────────┘
```

While that broadcast is still open, the hover text and the grey menu line are **Not registered — need pin registration**.

**2.5**

```
┌──────────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                            │   grey
│ Not registered — need pin registration           │   grey
├──────────────────────────────────────────────────┤
│ Restart Agent                                    │
└──────────────────────────────────────────────────┘
```

Dismissing the notification leaves the tray on that line. Clicking the notification, or clicking the tray icon, opens the PIN window. Closing that window does not clear the line. It stays until the broadcast stops, and then the tray goes back to **Not registered — listening for server broadcast**. A click after that opens the listening window again.

### 2.6 A bulk broadcast

Hearing bulk registration enrolls this machine without asking for a number when `argusrm-server.lan` on this machine's default gateway is the broadcast address. Any other bulk broadcast leaves the tray on **Not registered — listening for server broadcast**. Typing an IP address and a PIN registers with that address and does not use that lookup. A PIN broadcast does not use it either. That is one attempt, as in **2.3**. The PIN window stays closed. When the server has accepted the request into the waiting list, a notification appears. At startup, if this machine is not registered, the service resolves `argusrm-server.lan` and enrolls with `0000` when that name returns an address. That lookup starts a one-minute timer. The first five calls try. Later calls return early until five minutes have passed. A miss does not start the timer. The broadcast check in this section still runs.

**2.6**

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                        │
│                                              │
│ Bulk registration pending                    │
└──────────────────────────────────────────────┘
```

The hover text and the grey menu line change to **Not registered — waiting for approval**.

**2.7**

```
┌──────────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                            │   grey
│ Not registered — waiting for approval            │   grey
├──────────────────────────────────────────────────┤
│ Restart Agent                                    │
│ Reset registration                               │
└──────────────────────────────────────────────────┘
```

**Reset registration** clears this machine's request and returns to **10**. It does not send another registration while this bulk registration stays open.

The tray stays on **2.7** until the controller accepts or rejects the machine, or the registration is reset. The hover is the same sentence as the grey line. A left click opens **2.8**.

### 2.8 Waiting window

**2.8**

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                     ✕  │
│                                              │
│                  (logo)                      │
│                                              │
│           Waiting for approval               │
│                                              │
│         Bulk registration pending            │
│                                              │
│                                              │
│              [ Manual connect ]              │
└──────────────────────────────────────────────┘
```

The title is **Argus RM Agent** and the release number, as in **Argus RM Agent 0.1.xx**. The Argus logo is on the page. The line **Waiting for approval** and the line under it, **Bulk registration pending**, are the same size. There is no clock and no information icon. It does not say it is listening for a broadcast.

Accept is **2.11**. Reject is **2.9**.

### 2.9 Rejected

When the controller rejects this machine, the desktop says so. A notification appears.

**2.9**

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                        │
│                                              │
│ Registration rejected                        │
└──────────────────────────────────────────────┘
```

The hover and the grey line leave **2.7**. If **2.8** is open, its large line becomes **Registration rejected**. Under it, the line is **The server rejected this machine. Ask the server to restart registration if it should be let in.** The window stays on that text. The machine does not send another registration while this bulk registration stays open. The next open is **2.10**.

### 2.10 Reject and register again

**Stop bulk registration**, then **Bulk registration** again. This machine hears that new broadcast and goes through **2.6**, **2.7**, and **2.8** once more. It is one new request, as in **6.6**.

### 2.11 Accepted

When the controller accepts this machine, the desktop leaves **2.7** and **2.8** and becomes **7**. The hover and the grey line are **Connected to management server**. Left click is **7.1**. The balloon is **7.3**.

## 3. Listening window

The window listens for the server’s registration broadcast. It does not mention the controller, and it does not show a command to type on the server. The close button stops the search.

**3**

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                     ✕  │
│                                              │
│                  (logo)                      │
│                                              │
│              Not registered                  │
│                                              │
│       Listening for server broadcast         │
│                                              │
│                                              │
│              [ Manual connect ]              │
└──────────────────────────────────────────────┘
```

The Argus logo is on the page. **Not registered** and **Listening for server broadcast** are the same size. There is no timer and no information icon. **Manual connect** is the only button, along the bottom.

## 4. On the controller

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

**Add agent** shows the number, a countdown, and a close button.

**4.1**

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

### 4.2 The six digits

**4.2**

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

**4.3**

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

**4.3** The line under the digits is **Registering with** the host. The tray sends the six digits and the host to the service. The service sends them to the registration port, with this machine’s name and the family `windows`.

### 4.4 What the server does with the number

A matching PIN is accepted at once. The server signs the machine’s certificate, stores the machine as a live agent, clears the PIN, and stops the broadcast. One number registers one machine.

On the server terminal:

```
Registration PIN has been used.
```

The controller dialog closes. The firewall allow list is updated, and the download listener is started.

The Windows window then counts down and closes.

**4.4**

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

## 5. Manual connect

**Manual connect** on **3** hides that button and shows an entry and **Connect**.

**5**

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                     ✕  │
│                                              │
│              Not registered                  │
│                                              │
│       Listening for server broadcast         │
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

## 6. Bulk registration on the controller

**Bulk registration** on the controller is the broadcast the Windows tray joins by itself. The machine does not type a PIN. It waits on this list until someone presses **Accept** or **Reject**, unless **Auto accept** is ticked. The server then accepts a new enroll itself.

On **Agent / Controller registration**, the current list has three buttons on the right.

**6.1**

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

On the desktop, a filled **Current** list starts with the machine name. An LXC guest shows the parent name, the jigsaw, then the container name. On mobile the same guest is the parent name, a dot, then the container name. A machine that is not a guest shows its own name. There is no Address column. The name column takes that extra width.

```
┌──────────────────────────────────────────────────────────┐
│ Agent / Controller registration                          │
│                                                          │
│  Current                                                 │
│                                                          │
│  sg2                          Agent   …                  │
│  sg2  [jigsaw]  web           Agent   …                  │
│                                                          │
│                        [ Agent ] [ Controller ]          │
│                        [ Bulk registration ]             │
└──────────────────────────────────────────────────────────┘
```

**Bulk registration** opens provisional registration and switches to **Pending**. **Agent** and **Controller** go inactive. **Bulk registration** itself is hidden while this is open. **Stop bulk registration** is the way back.

**6.2**

```
┌──────────────────────────────────────────────────────────┐
│ Agent / Controller registration                          │
│                                                          │
│  Pending                                                 │
│                                                          │
│  [ Stop bulk registration ]  [ ] Auto accept             │
│                          [ Reject ]  [ Accept ]          │
│                                                          │
│  ┌──────────────────────────────┐  [ Select all ]       │
│  │ Search                       │                        │
│  └──────────────────────────────┘                        │
│                                                          │
│              No machines                                 │
└──────────────────────────────────────────────────────────┘
```

**Auto accept** starts unticked. Ticking it calls `Offering.auto_accept`. The server stores that flag and tells every controller with `event.pair` action `auto`. A controller that opens, reconnects, or selects this page also asks `Offering.is_auto_accept`, at the same moments it asks whether bulk registration is open. Closing the controller leaves the flag on. **Stop bulk registration** clears it. The next open starts unticked.

While the tick is on, the dashboard square says **Bulk registration open (auto accept on)**. While it is off, the square stays **Bulk registration active**.

A machine that enrolls while the tick is off appears as a row: its address, and its name when it sent one. The row starts unticked. **Select all** ticks every row the search is showing, and the button becomes **Select none** once they are all ticked. A row that arrives after that stays unticked. Rows already waiting when the tick is turned on stay until **Accept** or **Reject**.

A machine that enrolls while the tick is on does not wait for **Accept**. The server accepts it. The row shows **pending agent completion** and cannot be ticked.

**6.3**

```
┌──────────────────────────────────────────────────────────┐
│  [ Stop bulk registration ]  [ ] Auto accept             │
│                          [ Reject ]  [ Accept ]          │
│                                                          │
│  ┌──────────────────────────────┐  [ Select all ]       │
│  │ Search                       │                        │
│  └──────────────────────────────┘                        │
│                                                          │
│   [ ]   192.0.2.50    DESKTOP-1                          │
│   [x]   192.0.2.51    DESKTOP-2                          │
└──────────────────────────────────────────────────────────┘
```

**Accept** starts the final step for each ticked row. The tick is cleared and that row cannot be ticked again. The tick column grows wider and becomes the status. Until the agent finishes connecting, the status is **pending agent completion**.

**6.4**

```
┌──────────────────────────────────────────────────────────┐
│  [ Stop bulk registration ]  [x] Auto accept             │
│                          [ Reject ]  [ Accept ]          │
│                                                          │
│  pending agent      192.0.2.51    DESKTOP-2              │
│  completion                                              │
│                                                          │
│   [ ]               192.0.2.50    DESKTOP-1              │
└──────────────────────────────────────────────────────────┘
```

**6.6** One machine is one row. A second enroll from that machine, while this bulk registration stays open, does not add a row.

**Reject** drops the ticked rows. That machine does not join this bulk registration again. It can join after **Stop bulk registration** and a new **Bulk registration**. That next join is **2.10**. Reject does not apply to a row already in **pending agent completion**. With nothing ticked, both buttons do nothing.

When the agent connects, the row leaves this list and the machine is live. The firewall allow list is updated then.

If the agent does not complete the connection, the status changes to **failed** and stays there. A later registration from a machine already accepted, while this flow is still open, is accepted on its own. It does not come back as a row that has to be ticked again. The status returns to **pending agent completion** for that new attempt. A machine that was rejected is not that case.

**6.7** **Stop bulk registration** closes the provisional opening. It clears every temporary row on this list. That includes a machine still waiting, and a row already showing **pending agent completion**. When the list is empty, **Pending** hides and the page returns to **Current**.

If the controller cannot reach the server, bulk shows **6.5**.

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

On the Windows machine, that wait is **2.6**, **2.7**, and **2.8**. A reject on this list is **2.9** on that desktop. An accept on this list is **2.11**.

## 7. The icon after the machine is accepted

Hover text: **Connected to management server**.

Left click is **7.1**.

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

Right click is **7.2**.

```
┌──────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                │   grey
│ Connected to management server       │   grey
├──────────────────────────────────────┤
│ Restart Agent                        │
└──────────────────────────────────────┘
```

**Register…** is absent for the same reason.

When the link comes up, including this first time, **7.3** appears at the bottom right.

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                        │
│                                              │
│ Connected to management server               │
└──────────────────────────────────────────────┘
```

When the link drops, a balloon says **Disconnected**. The hover text still changes either way.

If the link comes up and drops more than twice within one hour, those two balloons stay off for the next 24 hours. The tray keeps updating its hover text and menu line. After 24 hours the balloons are allowed again.

## 8. An existing machine starts

A machine that already has a certificate starts in the same state as a dropped link. The service and the tray come up. No window opens. The hover text is **Disconnected**, and the menu is **Restart Agent** and **Reset registration**.

Installing the agent again does not remove a saved registration. The machine keeps trying that server. **Reset registration** is what removes it. That result is [10](#10-after-reset).

It then connects in the tray. No window opens on its own. The hover text and the grey menu line change to **Connecting**. **Connecting** is only this dial. Any other state keeps its own sentence.

**8.1**

```
┌──────────────────────────────────────────────┐
│                                    10:41     │
│                                              │
│                              ( bird )        │
│                            Connecting        │
└──────────────────────────────────────────────┘
```

**8.2**

```
┌──────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                │   grey
│ Connecting                           │   grey
├──────────────────────────────────────┤
│ Restart Agent                        │
│ Reset registration                   │
└──────────────────────────────────────┘
```

A left click while the line is **Connecting**, or while a restart is in progress, opens **8.3**. It names the server it is calling and counts down the attempt.

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                     ✕  │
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

## 9. The link drops

A boot of a registered machine begins here, then moves to **Connecting** in the tray. After that, a drop returns here.

The service keeps the certificate and tries the server again. The hover text becomes **Disconnected**, unless the service has a more specific sentence. That sentence is then both the hover text and the body of the window. The **Disconnected** balloon appears unless the up-and-down balloons are in their 24-hour quiet period. A drop does not offer registration again.

Left click is **9.1**.

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                     ✕  │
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

**Restart** restarts the service. Resetting the registration stays on the menu. The hint under **Disconnected** points there. What happens after that reset is [10](#10-after-reset).

Right click is **9.2**.

```
┌──────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                │   grey
│ Disconnected                         │   grey
├──────────────────────────────────────┤
│ Restart Agent                        │
│ Reset registration                   │
└──────────────────────────────────────┘
```

A server that refuses the certificate deletes it and lands in [10](#10-after-reset). The next left click opens **10.2**.

A server that does not answer leaves the certificate in place. The tray stays on **Disconnected**. **Reset registration** is the way back to listening. **Restart Agent** only restarts the service.

## 10. After reset

**Reset registration** clears the saved certificate. Nothing is left to try. A later start does not call the old server. Installing the agent again after a reset does not bring that registration back. Installing again without a reset keeps the saved registration and keeps trying it.

The hover text and the grey menu line are **2.1**. The menu is **Restart Agent** only.

**10.1**

```
┌──────────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                            │   grey
│ Not registered — listening for server broadcast  │   grey
├──────────────────────────────────────────────────┤
│ Restart Agent                                    │
└──────────────────────────────────────────────────┘
```

A left click opens **10.2**. The large line is **Not registered**. Under it, the line is **Listening for server broadcast**. It does not say it is trying to connect. The listen stays up, as in **2.3**.

**10.2**

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                     ✕  │
│                                              │
│                  (logo)                      │
│                                              │
│              Not registered                  │
│                                              │
│       Listening for server broadcast         │
│                                              │
│                                              │
│              [ Manual connect ]              │
└──────────────────────────────────────────────┘
```

Reset replaces whatever window is open. A window that was **8.3** or **9.1** becomes **10.2** at that moment. It does not stay on the attempt that just failed.

## 11. The versions differ

The hover text is `The server is 0.1.80. This client is 0.1.84.` The link is down, and **Register** is withheld. Restarting is the way to pick up a newer agent. **Retry** asks the current one to call the server again.

Left click is **11.1**.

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

**Retry** leaves the window open and changes it to **11.2**.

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

## 12. Restart

**Restart** on the window, and **Restart Agent** on the menu, ask Windows for administrator access and run the tray program with `--restart`.

While that is in progress the hover text is **Restarting agent…**. The menu line is grey. The menu’s **Restart Agent** is grey. A left click opens the connecting window: it names the server and counts down the attempt. When the link comes up, that window says it is connected and closes on its own shortly after. If the attempt ends with no link, the window becomes **The agent is not connected**.

Administrator access refused is **12.1**.

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                     ✕  │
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

When the elevated program exits, **12.2** confirms success.

```
┌──────────────────────────────────────────────┐
│ Argus RM Agent 0.1.xx                        │
│                                              │
│ The agent service has been restarted.        │
└──────────────────────────────────────────────┘
```

A failed exit opens the same failure window. Exit code 5 uses the same two lines, **Could not restart service** and **I need administrator privileges to do that.** Exit code 1060 says “The Argus agent service is not installed.” Any other code says `Restart exited with code N.`

## 13. Remote control

This is separate from registration. While an administrator is controlling the desktop, the hover text is **Remote control active**, and **13** says:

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

## 14. Other sentences on the connect window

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
