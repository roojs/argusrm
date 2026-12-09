# Controller startup

What the controller shows from the moment it opens, until the main window is up.

Linux and Android use the same windows. Android does not register with a server on the same machine. Closing this window quits the controller, unless the main window is already open or the registration window is still open on top of it.

With one or more saved servers, startup is only a timer. It tries the first, then the next, until one answers. Buttons wait until every saved server has failed.

## No saved server

Nothing has been registered on this controller. The window is already hunting. The heading is **Not registered**. **Add a connection**, when a company is already saved, uses this same window with the heading **Add a connection**.

```
┌──────────────────────────────────────────────┐
│ Argus Remote Manager 0.1.xx               ✕  │
│                                              │
│                  (logo)                      │
│                                              │
│              Not registered                  │
│                                              │
│       Looking for a management server        │
│                                              │
│  Issue a registration PIN on another         │
│  controller.                                 │
│                                              │
│     [ Connect to machine by IP address ]     │
│                                              │
│ [ Connect to Argus RM server on this machine ] │
└──────────────────────────────────────────────┘
```

The Argus logo is on the page. **Not registered** and **Looking for a management server** are the same size. There is no timer and no information icon. The next line is **Issue a registration PIN on another controller.** **Connect to machine by IP address** is the only button on Android.

On Linux, **Connect to Argus RM server on this machine** sits under that. It registers with the server on this machine. The hunt keeps going until a broadcast is heard or that registration finishes. The startup dialog is not open beside this window.

The saved list could not be read:

```
┌──────────────────────────────────────────────┐
│ Argus Remote Manager 0.1.xx               ✕  │
│                                              │
│             Could not connect                │
│                                              │
│     (the error from the saved list)          │
│                                              │
│    [ Retry ]   [ Add new Management server ]  │
└──────────────────────────────────────────────┘
```

On Linux the second button is **Register on this machine**. **Retry** reads the list again.

## Register on this machine

**Connect to Argus RM server on this machine** registers this controller with the server on this machine. It asks the system for administrator access, and that server issues a certificate. The hunt window closes. While that runs, the startup window has no buttons.

```
┌──────────────────────────────────────────────┐
│ Argus Remote Manager 0.1.xx               ✕  │
│                                              │
│            Registering server                │
│                                              │
└──────────────────────────────────────────────┘
```

The system’s own administrator dialog is the only prompt. When the server returns a certificate, this window names it and then connects. It does not wait for a button.

```
┌──────────────────────────────────────────────┐
│ Argus Remote Manager 0.1.xx               ✕  │
│                                              │
│            Server registered                 │
│                                              │
│               office-server                  │
│                                              │
└──────────────────────────────────────────────┘
```

That page is replaced at once by the connecting window below, for that server. The main window opens when the server answers.

A server that says this machine is already registered:

```
┌──────────────────────────────────────────────┐
│ Argus Remote Manager 0.1.xx               ✕  │
│                                              │
│            Could not register                │
│                                              │
│     This machine is already registered.      │
│                                              │
│  Use re-register to clear the local save     │
│  and issue a new certificate on this server. │
│                                              │
│       [ Re-register this machine ]           │
└──────────────────────────────────────────────┘
```

**Re-register this machine** clears the saved certificate and asks the local server for a new one. The heading while that runs is **Re-registering**.

Any other failure uses the heading **Could not register** and the server’s sentence as the body. The buttons are **Retry** and **Register on this machine**. **Retry** runs the same registration again.

Administrator access was not granted, or the program that asks for it is missing:

```
┌──────────────────────────────────────────────┐
│ Argus Remote Manager 0.1.xx               ✕  │
│                                              │
│   Could not request administrator access     │
│                                              │
│   Administrator access was not granted.      │
│                                              │
│     [ Retry ]    [ Register on this machine ] │
└──────────────────────────────────────────────┘
```

A missing `pkexec` uses the same heading. The body is “pkexec was not found.” There are no buttons. Android never shows this page. Registering on this machine is Linux only.

## Add a connection

**Add a connection** is that same hunt, with the heading **Add a connection**. A company is already saved, so the window does not say **Not registered**. It does not open **Connecting** as well. **Add new Management server** on **Could not connect** opens it. The last row on **Switch company** opens it too. A controller with no saved server is already on the **Not registered** hunt, so that startup does not ask for a further button. The window does not mention a command to type on the server.

```
┌──────────────────────────────────────────────┐
│ Argus Remote Manager 0.1.xx               ✕  │
│                                              │
│                  (logo)                      │
│                                              │
│             Add a connection                 │
│                                              │
│       Looking for a management server        │
│                                              │
│  Issue a registration PIN on another         │
│  controller.                                 │
│                                              │
│     [ Connect to machine by IP address ]     │
│                                              │
│ [ Connect to Argus RM server on this machine ] │
└──────────────────────────────────────────────┘
```

Closing this window, when it was opened on top of another page, returns to that page. The main window is still there. Nothing named **Connecting** is left behind. A controller whose saved companies have all failed returns to **Could not connect**. Closing it when it is the only window quits the controller.

Hearing a registration broadcast does not use a notification. This window is already open. It moves to the six digits.

```
┌──────────────────────────────────────────────┐
│ Argus Remote Manager                      ✕  │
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

The entry takes six digits. The placeholder is `000000`. After the sixth digit, registration starts on its own. Enter does the same. The line under the entry becomes **Registering with 192.0.2.10…**.

The controller sends the six digits with this user’s name and this machine’s name, and it asks for a controller certificate.

A matching PIN is accepted at once. This window closes. The startup window shows **Server registered** and the server’s name, then the connecting window, then the main window.

A wrong number, a number typed after the sixty seconds, or a closed registration stays on the PIN entry and says:

```
The management server rejected the request.
```

**Connect to machine by IP address** hides that button and shows an entry and **Connect**. An empty entry says “Enter an IP address or domain”. A bad port says “Bad address”. Until the registration port answers, the line is “192.0.2.10 is not active”. When it answers, the six-digit step is the same.

A host may include a port, as `192.0.2.10:1234`. Without a port, the registration port is used.

The other registration sentences are the same as on the Windows agent:

| What happened | What the window says |
| --- | --- |
| Broadcast heard nothing | No management server found |
| The broadcast had no server id | No server id |
| The six digits were sent with no server | No management server found |
| The server answered that this controller is already registered | This machine is already registered. |
| The server returned no certificate | The server did not return a connection. |

“No management server found” stays on screen while the window keeps listening. The PIN entry is shown again after a refusal, so another six digits can be tried while the number is still open.

## ⏱️ One or more saved servers

This is the controller starting up, when one or more servers are already saved. It tries the first. When that one does not answer, this same window tries the next, then the next. It does not ask which one, and there is no choose dialog.

🚫 The layout on screen now puts **Deregister locally** and **Connect a remote machine** under **Connecting**, before a try has failed.

```
┌────────────────────────────────────────────────────────┐
│ Argus Remote Manager 0.1.xx                         ✕  │
│                                                        │
│                      Connecting                        │
│                                                        │
│  [ Deregister locally ]    [ Connect a remote machine ]│
└────────────────────────────────────────────────────────┘
```

The window:

```
┌──────────────────────────────────────────────┐
│ Argus Remote Manager 0.1.xx               ✕  │
│                                              │
│                Connecting                    │
│                                              │
│                 ( timer )                    │
│                                              │
│                  8                           │
│                                              │
│            Trying 192.0.2.10                 │
│                                              │
└──────────────────────────────────────────────┘
```

The number under the timer is the seconds this company has been tried. It is the large line. There is no button. The address is the line under the number. The company’s name is not on this window. When that address does not answer, the number starts again and the address line changes to the next saved company.

When the address answers and the session is opening, the address line becomes **Opening 192.0.2.10**. The timer keeps counting. The buttons stay off.

When the server accepts the session, this window closes and the main window opens. There is no second “connected” dialog.

## None of the saved servers answer

The timer tries every saved company before this page. This is the first time the window offers a button.

```
┌──────────────────────────────────────────────┐
│ Argus Remote Manager 0.1.xx               ✕  │
│                                              │
│             Could not connect                │
│                                              │
│  None of the saved management servers        │
│  answered.                                   │
│                                              │
│            [ Deregister locally ]            │
│                  [ Retry ]                   │
│       [ Add new Management server ]          │
└──────────────────────────────────────────────┘
```

**Retry** starts the timer again, from the first saved company.

**Deregister locally** forgets every saved company. The heading while that runs is **Deregistering**, and the buttons hide. It then opens the hunt: **Not registered**, looking for a management server. On Linux, **Connect to Argus RM server on this machine** is on that window.

**Add new Management server** is also on this page, because none of the saved companies answered and the controller still needs a place to connect. It opens **Add a connection**. The heading is **Add a connection**, because those companies are still saved. The window is already waiting for a broadcast.

A failure to forget uses **Could not deregister**, the error as the body, and **Retry** with **Add new Management server**. On Linux, once the list is already empty, that second button is **Register on this machine**.

A session that reached an address and was then refused moves on to the next saved company. This page is used when every saved company has failed that way too. The body is the last session’s sentence.

## The versions differ

The session reached the server, and the server refused it because the versions differ. The saved certificate stays. The timer has already tried any other saved company. This page does not offer a new registration.

```
┌──────────────────────────────────────────────┐
│ Argus Remote Manager 0.1.xx               ✕  │
│                                              │
│      Could not connect to 192.0.2.10         │
│                                              │
│  office-server                               │
│  The server is 0.1.80. This client is        │
│  0.1.84.                                     │
│                                              │
│                 [ Retry ]                    │
└──────────────────────────────────────────────┘
```

The heading names the address. The body names the saved server when that name is not the address, then the version sentence.

**Retry** opens the session again. It is the only button. Another company is chosen from **Switch company** after a main window is open.

## Switch company

The sidebar row is **Switch company**. It is the row that is now **Settings**. A server here is the company that owns it, so the row is not named for the server.

The page lists the saved companies. The one this window has open is marked. Another row connects to that company: the connecting timer runs, and when it answers this window is replaced by one for that company. When it does not answer, the timer tries the other saved companies, and **Could not connect** is shown only after every one has failed. The choose dialog is not used.

**Deregister and disconnect** sits on the open company’s row. It is a hold, not a click. Holding it closes the main window. When another company is saved, the connecting timer starts for the first of those. When none is saved, the window is **Not registered**, looking for a management server.

The last row on **Switch company** is **Add a connection**. It opens the registration window above, with the heading **Add a connection**, already waiting for a server broadcast. The companies already saved stay saved. When the new one is accepted, the connecting timer tries that new server, and the main window switches to it.
