# Feature: Repository Initialization with Git Subtrees

## Description
Initialize the claude-code-start git repository and add claude-bootstrap and marvin-template as git subtrees under upstream/.

## Acceptance Criteria
1. Git repo initialized in claude-code-start/
2. Remote `bootstrap` added pointing to https://github.com/alinaqi/claude-bootstrap.git
3. Remote `marvin` added pointing to https://github.com/SterlingChin/marvin-template.git
4. Git subtree added at upstream/claude-bootstrap from bootstrap main
5. Git subtree added at upstream/marvin-template from marvin main
6. Directory structure: upstream/claude-bootstrap/ and upstream/marvin-template/ contain full repo contents
7. custom/ directory created with skills/, commands/, templates/ subdirectories
8. integrations/ directory created (will hold marvin integrations)

## Test Cases
| # | Test | Input | Expected Output |
|---|------|-------|-----------------|
| 1 | Git repo exists | ls .git | .git directory exists |
| 2 | Bootstrap remote | git remote -v | bootstrap remote pointing to alinaqi/claude-bootstrap |
| 3 | Marvin remote | git remote -v | marvin remote pointing to SterlingChin/marvin-template |
| 4 | Bootstrap subtree | ls upstream/claude-bootstrap/skills | Skills directories present |
| 5 | Marvin subtree | ls upstream/marvin-template/.claude | Commands and skills present |
| 6 | Custom dir | ls custom/ | skills/, commands/, templates/ exist |

## Dependencies
None - this is the first task

## Files
- upstream/claude-bootstrap/ (subtree)
- upstream/marvin-template/ (subtree)
- custom/skills/.gitkeep
- custom/commands/.gitkeep
- custom/templates/.gitkeep
