# Feedback log: what the handler taught us

**Handler played by:** AI chat / prototype testing  
**Version tested:** My own / version 1

| # | Claim and screen | What she did or said | The rule for the real version | Test case: open, do, must happen |
|---|---|---|---|---|
| 1 | C-1204, AI summary | "The bill amount is not Rs 1,45,000. The actual net payable is Rs 1,30,350." | Always compare the claimed amount with the actual bill total and highlight differences. | Open C-1204. Check amounts. Must show Rs 1,45,000 and Rs 1,30,350 with mismatch highlighted. |
| 2 | C-1204, decision | "The supervisor button should move this claim to the supervisor." | Claims above Rs 1,00,000 must move to Awaiting supervisor when the handler clicks the supervisor button. | Open C-1204, click Approve and send to supervisor. Status must become Awaiting supervisor. |
| 3 | C-1210, decision | "Why can I not approve this claim? The repair estimate is missing." | Claims with incomplete documents must never show Approve or Reject buttons. | Open C-1210. Only Ask customer for the missing document and Document received must appear. |
| 4 | C-1201, decision | "This claim is within my approval limit." | Ready claims up to Rs 1,00,000 can be approved or rejected by the handler. | Open C-1201. Approve and Reject buttons must appear. |
| 5 | C-1204, decision | "Why does it say Claim approved by Sunita when the amount mismatch is unresolved?" | An unresolved amount mismatch must be clearly flagged and must not be treated as an approved claim. | Open C-1204. Check the amount mismatch and decision status. The system must not imply final approval while the mismatch is unresolved. |
| 6 | C-1208, decision | "The two-year waiting period is not visible on the decision screen." | Critical policy restrictions must be prominently displayed before the handler makes a decision. | Open C-1208. Check the policy start date, surgery date and waiting period. The warning must be visible on the decision screen before approval or rejection. |

## The wrong AI answer she found, and what the real version will do about it

The AI draft showed Rs 1,45,000 as the bill amount for C-1204. The actual bill showed Rs 1,30,350. The real version must compare the attached bill and highlight the mismatch instead of blindly trusting the AI answer.

## The changes I made (Job D), and the results of my tests

I corrected the C-1204 bill amount display and fixed the Approve and send to supervisor button. Testing confirmed the correct bill amount and the Awaiting supervisor status.

During Sunita's roleplay, I also identified two further improvements: C-1204 should not imply approval while an amount mismatch remains unresolved, and C-1208 must display its two-year waiting-period warning clearly on the decision screen.

These are additional changes required for the real version.