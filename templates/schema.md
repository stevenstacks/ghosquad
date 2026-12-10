schema: 2

# Ghosquad schema

Scripts read the tables below. Keep the column order.

## Keys

| key | since | values | when | not_used | question |
|---|---|---|---|---|---|
| schema | 2 | * | - | - | (set by setup) |
| name | 2 | * | - | - | A short name for this profile, for example "work". |
| type | 2 | team,solo | - | - | Is this folder for team work or solo work? |
| runtime | 2 | herdr,orca,plain | - | plain | Which tool runs the builders? |
| tickets | 2 | jira,linear,github,none | - | none | Where are your tickets? |
| ticket_access | 2 | * | tickets!=none | - | How do I read and comment on a ticket? For example, "the jira MCP". |
| pr_host | 2 | bitbucket,github,gitlab | - | - | Where are your pull requests? |
| pr_create | 2 | cli,link | - | - | Do I open the PR, or give you a link? |
| branch | 2 | * | - | - | Branch name pattern, for example "{type}/{KEY}". |
| max_rounds | 2 | 1,2,3,4,5 | - | - | Max fix rounds before I change the plan. |
| approve | 2 | * | - | - | Which steps wait for you? Merge always waits. |
| status_comment | 2 | true,false | tickets!=none | false | Do I keep one status comment on the ticket? |
| tester_trigger | 2 | status,pr | tickets!=none | - | When does testing start: a ticket status, or a PR? |
| memory | 2 | * | - | - | Where do I keep memory? |
| backup | 2 | ghosquad,all,manual | - | manual | Which sessions do I back up? |
| vault | 2 | * | - | off | Do you also want a copy in a notes vault? Give a path, or off. |

## Roles

| role | since | can_off | rule |
|---|---|---|---|
| leader | 2 | no | The strongest model available. |
| skeptic | 2 | yes | Strong, and from a different model family than the Leader. |
| builder | 2 | yes | Standard for important tasks. Light for routine tasks. |
| inspector | 2 | yes | Standard, and it must read images. |
| tester | 2 | yes | Standard. |
| writer | 2 | yes | Mid-level, writes clear text, low cost. Must read stdin. |
