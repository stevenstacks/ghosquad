schema: 5

# Ghosquad schema

Scripts read the tables below. Keep the column order.

## Keys

| key | since | values | when | not_used | question |
|---|---|---|---|---|---|
| schema | 2 | * | - | - | (set by setup) |
| name | 2 | * | - | - | A short name for this profile, for example "work". |
| type | 2 | team,solo | - | - | Is this folder for team work or solo work? |
| runtime | 2 | herdr,orca,plain | - | plain | Which tool runs the builders? |
| host | 4 | agy,claude-code,omp,opencode | - | - | Which tool runs your Leader most of the time? A Leader on Claude Code uses your Claude plan; on AGY, OMP or OpenCode with a non-Claude model it does not. |
| tickets | 2 | jira,linear,github,none | - | none | Where are your tickets? |
| ticket_access | 2 | * | tickets!=none | - | How does Ghosquad read and comment on a ticket? For example, "the jira MCP". |
| pr_host | 2 | bitbucket,github,gitlab | - | - | Where are your pull requests? |
| pr_create | 2 | cli,link | - | - | Who opens the PR: Ghosquad (cli), or you from a link (link)? |
| branch | 2 | * | - | - | Branch name pattern, for example "{type}/{KEY}". |
| max_rounds | 2 | 1,2,3,4,5 | - | - | Max fix rounds before Ghosquad changes the plan. |
| approve | 2 | * | - | - | Which steps wait for your yes: plan, push, pr? |
| merge | 3 | developer,ask | - | - | Who merges: only you (developer), or Ghosquad after your yes (ask)? |
| status_comment | 2 | true,false | tickets!=none | false | Does Ghosquad keep one status comment on the ticket? |
| tester_trigger | 2 | status,pr | tickets!=none | - | When does testing start: a ticket status, or a PR? |
| tester_when | 3 | before_merge,after_merge | - | - | Does testing happen before or after the merge? |
| ticket_flow | 3 | * | tickets!=none | - | Your ticket statuses in order, for example "Todo > In Progress > Done". |
| qa_status | 3 | * | tickets!=none | - | Which ticket status means QA can start? |
| memory | 2 | * | - | - | Where does Ghosquad keep memory? |
| backup | 2 | ghosquad,all,manual | - | manual | Which sessions does Ghosquad back up? |
| vault | 2 | * | - | off | Do you also want a copy in a notes vault? Give a path, or off. |
| decide | 5 | ask,auto | - | ask | Does Ghosquad decide safe choices alone (auto), or ask you as before (ask)? |
| sync | 5 | git,off | - | off | Does Ghosquad sync memory between your devices with git (git), or not (off)? Update every device before you set git. |
| git_email | 5 | * | - | off | Which git email do the repos of this profile use? Give the email, or off. |

## Roles

| role | since | can_off | rule |
|---|---|---|---|
| leader | 2 | no | The strongest model available. |
| skeptic | 2 | yes | Strong, and from a different model family than the Leader. |
| builder | 2 | yes | Standard for important tasks. Light for routine tasks. It runs most often, so prefer the plan with the most quota. |
| inspector | 2 | yes | Standard, and it must read images. |
| tester | 2 | yes | Standard. |
| writer | 2 | yes | Mid-level, writes clear text, low cost. Must read stdin. It runs after every session, so keep it off a small plan. |
