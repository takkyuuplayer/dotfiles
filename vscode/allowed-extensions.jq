# Prints the extension IDs in "extensions.allowed" of settings.json, one per line.
# Run with `jq -Rrs`. Anything but a non-empty object of `"publisher.name": true` is an error.

# VS Code accepts trailing commas, but jq does not. Strings are matched first, so they stay as is.
# Comments are not supported and make fromjson fail.
gsub("(?<string>\"(?:\\\\.|[^\"\\\\])*\")|,(?=\\s*[}\\]])"; .string // "")
| fromjson
| ."extensions.allowed"
| if type == "object" and length > 0 then to_entries[]
  else error("extensions.allowed must be a non-empty object") end
| if .value == true and (.key | test("\\A[a-z0-9][a-z0-9-]*\\.[a-z0-9][a-z0-9._-]*\\z")) then .key
  else error("extensions.allowed must map lowercase extension IDs to true: \(.key)") end
