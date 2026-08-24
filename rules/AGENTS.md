# EngiFoundry session entry

When this Antigravity plugin is active, load the bundled `engifoundry` Skill in full exactly once at the start of the session and follow it as the session entry before responding to the user. If it is already loaded in the current session, do not load it again. This rule only establishes the entry; the Skill decides whether any runtime routing applies.
