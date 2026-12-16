# Run from the repository root. Inspect the Git index, including staged changes.
require "yaml"
require "open3"

def git(*args)
  output, status = Open3.capture2("git", *args)
  abort "Git #{args.first} failed" unless status.success?
  output
end

def mapping(text)
  value = YAML.safe_load(text)
  value.is_a?(Hash) ? value : {}
rescue Psych::Exception
  {} # Parser errors can include sensitive lines.
end

def problem(path, reason)
  warn "#{path.dump} - #{reason}"
  @failed = true
end

# Check raw identities before mailmap substitution. Never log an email address.
abort "Full history required for the email check" if git("rev-parse", "--is-shallow-repository").strip == "true"
noreply = /\A(?:[a-z0-9+\[\]_-]+@users\.noreply\.github\.com|noreply@github\.com)\z/i
git("log", "--all", "--format=%H%x00%ae%x00%ce").each_line do |line|
  oid, author, committer = line.chomp.split("\0", -1)
  problem(oid, "use a GitHub noreply author email") unless noreply.match?(author)
  problem(oid, "use a GitHub noreply committer email") unless noreply.match?(committer)
end

files = git("ls-files", "-z").split("\0")
git("ls-files", "-ci", "-z", "--exclude-from=.gitignore").split("\0").each do |path|
  problem(path, "tracked despite repository ignore rules")
end

# Report filenames only. Never print matched values.
sensitive = %r{
  BEGIN\s+[^-\n]*PRIVATE\s+KEY | bearer\s+\S+ |
  \b(?:password|token|api[_-]?key)["']?\s*[:=]\s*\S+ |
  \b(?:gh[pousr]_|github_pat_|sk-)[a-z0-9_-]{20,} |
  /(?:Users|home)/[a-z0-9_.-]+/
}ix
files.each do |path|
  data = git("show", ":#{path}")
  next if data.include?("\0")
  problem(path, "possible credential or personal path") if data.scrub.match?(sensitive)
end

skills = files.grep(%r{/}).map { |path| path.split("/").first }.uniq - [".github"]
abort "No skill packages found" if skills.empty?
skills.each do |name|
  path = "#{name}/SKILL.md"
  unless files.include?(path)
    problem(path, "missing skill instructions")
    next
  end

  text = git("show", ":#{path}").gsub("\r\n", "\n")
  header, body = text.match(/\A---\n(.*?)\n---(?:\n|\z)(.*)\z/m)&.captures
  fields = mapping(header.to_s)
  problem(path, "expected only name and description") unless fields.keys.sort_by(&:to_s) == %w[description name]
  unless fields["name"] == name && name.size <= 64 && name.match?(/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/)
    problem(path, "invalid name or folder mismatch")
  end
  desc = fields["description"]
  unless desc.is_a?(String) && (1..1024).cover?(desc.strip.size) && !desc.match?(/[<>]|\[TODO:/)
    problem(path, "invalid description")
  end
  problem(path, "empty instructions") if body.to_s.strip.empty?
  text.scan(%r{\]\(((?:references|assets|scripts)/[^)#]+)}) do |target|
    problem(path, "missing linked resource #{target.first.dump}") unless files.include?("#{name}/#{target.first}")
  end

  metadata = "#{name}/agents/openai.yaml"
  next unless files.include?(metadata)
  interface = mapping(git("show", ":#{metadata}"))["interface"]
  unless interface.is_a?(Hash) && %w[display_name short_description default_prompt].all? { |key|
    interface[key].is_a?(String) && !interface[key].strip.empty?
  }
    problem(metadata, "invalid interface metadata")
  end
end

exit 1 if @failed
puts "Validated #{skills.size} skills and scanned #{files.size} tracked files."
