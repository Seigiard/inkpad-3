# Kaft exit trial on PB740

Check whether Home accepts input and can reopen Kaft after a reader
disappears without cleanup. This tests the desktop response to process
loss. It bypasses the production wrapper and its crash retry policy.

Verify that both paths below are absent. Copy only the shortcut and eject.

1. Exit regular Kaft. Open **Приложения → KaftRecovery** once.
2. Leave the sample text visible. After about five seconds the test reader
   should exit. Note the foreground screen before pressing anything.
3. Check Home and open regular Kaft. Turn a page, press Home and connect USB.
   If the sample stays open for 20 seconds, return Home and report that
   outcome instead. Do not start a second reader during the trial.
4. Save the result privately. Remove only the verified shortcut and its
   result. A reboot clears temporary files.

- `applications/KaftRecovery.app` uses installed code and resources with
  a fresh temporary working directory, settings, book and patch. The patch
  checks the active task and sample path before calling process-local
  `_exit(137)`. It never sends a signal to another process.
- `applications/launcher-poc/recovery.log` blocks a second run.
  `patch-ready` confirms the hook loaded. `sample-open` starts the five-second
  timer after Kaft reports the sample. `other-document`, `document-changed`
  and `inactive` explain why the test skipped the exit.
  `reader-active` means the regular reader was running. Only `trial-exit`
  confirms the armed exit. The result cannot establish which task appeared
  next or whether it accepted input.
