# Where the data go

## A live session

| Place | What is there | How long |
|---|---|---|
| Participant's phone | a random identifier and, if used, the session PIN, in the browser | until the browser data are cleared |
| Relay | encrypted messages passing through; a secret for the running session. No names or answers are written | the secret: while the session runs |
| Session run in R | names, codes, answers, times in `knotly-....rds` on the computer | until you delete the file |
| Session run in the browser (also from Stata) | the same, in the browser of that computer | until you delete it; old sessions are removed after 7 days, when knotly is next opened |
| Your exports and backups | whatever you saved | until you delete them |

Messages between phones and the computer are encrypted with a key that is in the QR code and is not sent to the
relay. The relay does see session codes, IP addresses, times and message sizes. It also delivers the page to the
phones, so whoever controls it could change that page.
What is encrypted is what participants send and the answers they get. The page they first load and error replies are
not, and a relay can hold back or repeat messages; it cannot read or change them, or send them to another place, without it
being noticed.

The default relay is a Cloudflare Worker on a private account of the knotly author. Its session objects are bound to
the European Union and request logs are switched off; Cloudflare, a US company, still processes the connections.
**For a study, settle with your data protection officer whether this is acceptable, or host the relay yourself**
(folder `selfhost/`). Without a relay (`relay = FALSE` in R, same network) nothing leaves your network, but the
messages are then not encrypted.

## A network question inside a survey

No relay. The answers are stored by your survey tool, so its data protection terms apply. The list of names is
part of the survey page: whoever can open the survey can read it. Restrict the survey to invited people.

## Before you start

- [ ] Ethics approval, or written confirmation that none is needed
- [ ] Entry in the record of processing activities; data protection officer asked
- [ ] Is a data protection impact assessment needed? (vulnerable people, sensitive ties, dependency on you)
- [ ] Contract with the relay or survey provider where one is required
- [ ] Who may open the data and the list of names; where they are stored (encrypted disk)
- [ ] Deletion date for names, backups and exports
- [ ] What happens to ties with people who did not consent
- [ ] If you teach the participants: who collects the data, so that nobody feels obliged
- [ ] Pilot with a few phones, and one test in the survey tool you will use

## Afterwards

| Task | In R | In the browser | With survey answers |
|---|---|---|---|
| Keep only who took part | `knotly_consenters()` | tick *only who took part* (behind the gear) | the same box in the survey builder |
| IDs instead of names | `knotly_pseudonymise()` | tick *IDs, not names* | the same box in the survey builder |
| Somebody withdraws | `knotly_remove()` | *Research: remove a person* | delete their row, and remove them from the result in R |

The two boxes apply to the *Research* files. Other exports and backups hold the data as they are.
