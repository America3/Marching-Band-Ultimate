# NativePass development

Read [PORTING.md](PORTING.md) before starting work on the game.

**At the end of every porting session, update PORTING.md and include the update in the changes you commit.** Do this even if the session ends with an unresolved bug. Keep the current status, remaining work, design decisions and JavaScript-to-Swift map accurate. Add a short dated entry with what changed, how it was tested, links to any relevant Actions runs, known failures and the most useful next step. Distinguish compiler success, simulator checks and real-device testing.

Preserve the native Swift implementation and the GitHub Actions build path for contributors without a Mac. The target covers offline play. Online head-to-head is out of scope. Keep personal saves and device backup contents out of commits.
