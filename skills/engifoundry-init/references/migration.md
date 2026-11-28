# EngiFoundry Migration

Use this only for an explicit request to migrate or upgrade. The current entry is `engifoundry.config.json`. If it points to an initialization record with status `complete`, use the existing entry as-is. The bundled handoff template is available when that project has no copy. Leave surplus legacy fields and directories alone.

For a project with only the old `.engifoundry.config.json` entry, inspect that file and the existing core paths before proceeding. Create the current core scaffold using Init when its targets are free. Keep existing task records and artifacts where they are. Report a conflicting core path and its contents before overwriting or moving anything. Run scaffold `check` after creating the current core scaffold.
