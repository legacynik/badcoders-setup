# claude-code-start

Starter repository for Claude Code projects, combining claude-bootstrap and marvin-template as upstream subtrees.

## Structure

- `upstream/claude-bootstrap/` - Git subtree from [claude-bootstrap](https://github.com/alinaqi/claude-bootstrap)
- `upstream/marvin-template/` - Git subtree from [marvin-template](https://github.com/SterlingChin/marvin-template)
- `custom/skills/` - Custom skill definitions
- `custom/commands/` - Custom command definitions
- `custom/templates/` - Custom templates
- `integrations/` - Marvin integrations
- `_project_specs/` - Project specifications and feature definitions

## Updating Subtrees

Pull latest changes from upstream:

```bash
git subtree pull --prefix=upstream/claude-bootstrap bootstrap main --squash
git subtree pull --prefix=upstream/marvin-template marvin main --squash
```
