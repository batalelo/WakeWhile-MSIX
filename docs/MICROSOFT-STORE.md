# Publishing WakeWhile to the Microsoft Store

This branch of the project packages the same program as MSIX. Everything the
Store needs is built by one script; what it cannot know is the identity
Partner Center assigns you, which is the one thing you have to fill in.

## Build it

```powershell
powershell -ExecutionPolicy Bypass -File tools\get-sdk.ps1   # once
.\build-msix.ps1
```

`get-sdk.ps1` fetches `makeappx`, `makepri` and `signtool`. They normally
arrive with the Windows SDK, which is a multi-gigabyte install wanting
administrator rights; the same executables are published in a NuGet package,
which is a 21 MB download that needs neither. Delete `tools\sdk` to undo it.

`build-msix.ps1` then:

1. runs `build.cmd`, so the tests gate the package the same way they gate the
   executable,
2. renders every package logo from `src/icon.c` — the same code the program
   draws its own window icon with, so the Store listing and the running app
   cannot drift apart,
3. writes the identity from `packaging\identity.txt` into the manifest,
4. builds `resources.pri` so the scaled logos resolve,
5. packs `build\WakeWhile.msix`.

About 84 KB.

## The one thing you must fill in

A package is identified by values Microsoft assigns you, not by ones you pick.
Reserve the name in Partner Center first, then open the app and go to
**Product management → Product identity**. Copy three values into
`packaging\identity.txt`:

```
Name=12345AbdallahElbatal.WakeWhile
Publisher=CN=A1B2C3D4-5E6F-7890-ABCD-1234567890AB
PublisherDisplayName=Abdallah Elbatal
Version=1.0.0.0
```

Until you do, the script builds with a local test identity and says so. That
package installs and runs on your own machine but **cannot be submitted** —
the Store rejects a package whose identity is not the one it issued.

`Version` must be four parts and the Store requires the last to be zero.

## Signing

You do not sign it. Microsoft signs Store packages for you, which is the whole
reason this route exists — the alternative, submitting a plain `.exe`, requires
a code signing certificate from a commercial CA at roughly $100–400 a year.

`-Sign` exists only for testing on your own machine:

```powershell
.\build-msix.ps1 -Sign
```

That creates a self-signed certificate and signs with it. To install the
result you also have to trust that certificate, which needs an administrator
prompt.

## Testing it before you submit

The easier route is loose registration, which skips signing entirely:

1. Settings → System → For developers → turn on **Developer Mode**
2. ```powershell
   Add-AppxPackage -Register .\build\pkg\AppxManifest.xml
   ```
3. WakeWhile appears in the Start menu. Run it and check that
   `%LOCALAPPDATA%\WakeWhile\WakeWhile.log` is being written.
4. ```powershell
   Get-AppxPackage *WakeWhile* | Remove-AppxPackage
   ```

That last check is the one that matters, and it is why the code changed at
all. It has been done; what follows records what it showed rather than what it
was expected to show.

| | |
|---|---|
| the app runs | yes, in the container, under `runFullTrust` |
| the window list fills | yes, so `EnumWindows` is not restricted |
| live readings appear | yes: CPU, disk, network with a connection count, memory |
| settings save | yes, `WakeWhile.ini` written on the first change |
| the log is written | yes |

So process enumeration, `OpenProcess` on other processes for their CPU, I/O
and memory counters, and `GetExtendedTcpTable` all work inside a package. That
was the open question and it is answered.

### Where the log actually ends up

Not necessarily where the program asked for it. Windows may redirect a
package's writes to `%LOCALAPPDATA%` into the package's own store:

    %LOCALAPPDATA%\Packages\<PackageFamilyName>\LocalCache\Local\WakeWhile\

It was seen doing exactly that on one run and writing to the plain
`%LOCALAPPDATA%\WakeWhile` on another, so it is not worth trying to predict.

That matters, because the log is the answer to "why will my machine not
sleep" and a log nobody can find answers nothing. So the tray menu has **Open
the log**, which asks the open file handle where it really is
(`GetFinalPathNameByHandleW`) and opens that folder with the file selected.
Right either way, and useful in the portable build too.

## What had to change in the program

An MSIX install folder is **read-only**. WakeWhile writes its log and its
settings beside the executable, which is the entire point of a single portable
file, and under a package that fails.

`src/datapath.c` decides at run time rather than at build time, so one source
tree serves both:

| Running | Log and settings go |
|---|---|
| as a plain executable | beside `WakeWhile.exe`, exactly as before |
| from inside a package | `%LOCALAPPDATA%\WakeWhile\` |

It asks `GetCurrentPackageFullName`, resolved through `GetProcAddress` so the
executable still loads on a Windows that predates app packages. Nothing else
in the program knows or cares which case it is in.

`tests/test_datapath.c` covers both branches, including creating a real file
in the app data folder, because the packaged branch cannot be reached by
running the test normally and a packaged build that cannot save its settings
is a broken one.

## Submitting

1. **Register**, if you have not already. Start at
   <https://storedeveloper.microsoft.com> and nowhere else — it is the only
   entry point that waives the $19 fee for an individual, and every other
   route lands you in the old paid flow. It asks for a government-issued ID
   and a selfie.
2. **Reserve the name.** Partner Center → Apps and games → New product →
   MSIX or PWA app → type `WakeWhile` → Check availability → Reserve product
   name.
3. **Fill in `packaging\identity.txt`** from Product management → Product
   identity, and rebuild.
4. **Start the submission.** Product release → Start submission. Six sections
   follow: Pricing and availability, Properties, Age ratings, Packages, Store
   listings, Submission options.
5. **Upload** `build\WakeWhile.msix` in Packages.
6. **Fill in the listing.** The text in
   [`STORE-LISTING.md`](STORE-LISTING.md) is written to paste straight in.
7. **Answer the `runFullTrust` question.** Certification asks why a packaged
   app needs full trust. The honest answer is short: WakeWhile enumerates the
   signed-in user's own windows, opens the chosen process and its children to
   read their CPU, I/O and memory counters, and holds a system power request
   while they are busy. It opens no sockets, touches no other user's session,
   and needs no elevation. The manifest says the same thing in a comment.

Certification for a first submission usually takes a few days.

## What to expect them to ask about

**Why it monitors other processes.** That is the product. Point at the README:
it watches one app the user explicitly picked, and every reading it takes is
shown on screen while it takes it.

**Whether it is a "mouse jiggler".** It is not, and the distinction is worth
making because that category is treated with suspicion. WakeWhile never
synthesises input; it calls `SetThreadExecutionState`, the documented API media
players use.

**Age rating.** No content, no network, no user data. The IARC questionnaire
comes out at 3+.

**Privacy policy.** The Store asks for a URL if an app collects anything.
WakeWhile collects nothing and has no telemetry, so answer no; if the form
insists on a URL anyway, a page saying exactly that is enough.
