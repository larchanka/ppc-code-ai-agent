# --- Tool definitions and tool execution ---
our @TOOLS = (
    {
        name => 'read_file',
        description => 'Read file contents, optionally between start_line and end_line (1-based, inclusive)',
        input_schema => {
            type => 'object',
            properties => {
                path       => { type => 'string', description => 'Path to the file to read' },
                start_line => { type => 'integer', description => 'Optional 1-based start line number (inclusive)' },
                end_line   => { type => 'integer', description => 'Optional 1-based end line number (inclusive)' },
            },
            required => ['path'],
        },
    },
    {
        name => 'write_file',
        description => 'Write content to a file (overwrite)',
        input_schema => {
            type => 'object',
            properties => {
                path    => { type => 'string', description => 'Target file path' },
                content => { type => 'string', description => 'Content to write' },
            },
            required => ['path', 'content'],
        },
    },
    {
        name => 'edit_file',
        description => 'Replace exact string occurrences in a file (must match uniquely unless replace_all is true)',
        input_schema => {
            type => 'object',
            properties => {
                path        => { type => 'string',  description => 'Target file path' },
                old_string  => { type => 'string',  description => 'Exact text to replace (must be non-empty)' },
                new_string  => { type => 'string',  description => 'Replacement text (must differ from old_string)' },
                replace_all => { type => 'boolean', description => 'Replace all occurrences of old_string (default: false)' },
            },
            required => ['path', 'old_string', 'new_string'],
        },
    },
    {
        name => 'list_dir',
        description => 'List contents of a directory',
        input_schema => {
            type => 'object',
            properties => { path => { type => 'string', description => 'Directory to list (defaults to current directory if omitted)' } },
            required => [],
        },
    },
    {
        name => 'grep',
        description => 'Search file contents using regular expressions',
        input_schema => {
            type => 'object',
            properties => {
                pattern        => { type => 'string',  description => 'Regular expression pattern to search for' },
                path           => { type => 'string',  description => 'Directory or file path to search (defaults to current directory)' },
                glob           => { type => 'string',  description => 'Optional file glob/extension filter (e.g. "*.pl", "*.pm")' },
                case_sensitive => { type => 'boolean', description => 'Whether matching is case-sensitive (default: true)' },
                max_matches    => { type => 'integer', description => 'Maximum number of matching lines to return (default: 50)' },
            },
            required => ['pattern'],
        },
    },
    {
        name => 'glob',
        description => 'Find files matching wildcard patterns (e.g. "**/*.pl", "src/*.pm")',
        input_schema => {
            type => 'object',
            properties => {
                pattern     => { type => 'string',  description => 'Wildcard pattern to match (e.g. "**/*.pl", "*.txt")' },
                path        => { type => 'string',  description => 'Directory to search (defaults to current directory)' },
                max_results => { type => 'integer', description => 'Maximum number of results to return (default: 100)' },
            },
            required => ['pattern'],
        },
    },
    {
        name => 'run_shell',
        description => 'Execute a shell command and return stdout/stderr',
        input_schema => {
            type => 'object',
            properties => {
                command    => { type => 'string',  description => 'Shell command to execute' },
                timeout    => { type => 'integer', description => 'Optional execution timeout in seconds' },
                max_output => { type => 'integer', description => 'Optional maximum output size in bytes (default: 8192)' },
            },
            required => ['command'],
        },
    },
    {
        name => 'fetch_url',
        description => 'Fetch content from an HTTP or HTTPS URL using the bundled curl toolchain',
        input_schema => {
            type => 'object',
            properties => {
                url       => { type => 'string',  description => 'URL to fetch (must start with http:// or https://)' },
                timeout   => { type => 'integer', description => 'Optional request timeout in seconds (default: 15)' },
                max_bytes => { type => 'integer', description => 'Optional maximum response size in bytes (default: 32768)' },
            },
            required => ['url'],
        },
    },
    {
        name => 'invoke_subagent',
        description => 'Delegate a task needing more than 2-3 sequential tool turns (or producing large/noisy outputs) to a sub-agent with isolated context, keeping the main context lean. Handle simple 1-3 step tasks directly. Returns the sub-agent\'s final summary.',
        input_schema => {
            type => 'object',
            properties => {
                task => {
                    type => 'string',
                    description => 'Self-contained task brief (the sub-agent sees none of this conversation): goal, exact file paths, constraints, and what to return',
                },
                subagent_type => {
                    type => 'string',
                    description => 'Sub-agent role: "plan" (strictly read-only exploration using read_file, list_dir, grep and glob) or "build" (default, full read, write, edit, and shell access)',
                },
                model => {
                    type => 'string',
                    description => 'Optional model ID override for this sub-agent; defaults to the main agent model if omitted',
                },
            },
            required => ['task'],
        },
    },
    {
        name => 'mcp_read_resource',
        description => 'Read a resource or remote skill (e.g. skill:// URI) from a connected MCP server',
        input_schema => {
            type => 'object',
            properties => {
                server => { type => 'string', description => 'Name of the connected MCP server' },
                uri    => { type => 'string', description => 'Resource or skill URI to read (e.g. skill://...)' },
            },
            required => ['server', 'uri'],
        },
    },
);

sub confirm {
    my ($msg) = @_;
    return term_status_with_blocked('question', $msg, sub {
        print "\n[Confirm] $msg\nProceed? [y/N] ";
        my $ans = read_line_interactive('', 0);
        return defined($ans) && $ans =~ /^y/i;
    });
}

sub confirm_tool {
    my ($prompt) = @_;
    die_if_interrupted();
    return 1 if $AUTO_MODE;
    if (defined $CURRENT_SUBAGENT_TYPE && length $CURRENT_SUBAGENT_TYPE) {
        $prompt = "[Sub-agent: $CURRENT_SUBAGENT_TYPE] $prompt";
    }
    return term_status_with_blocked('permission', $prompt, sub {
        my $ok = confirm($prompt);
        die_if_interrupted();
        return $ok;
    });
}

sub get_subagent_tools {
    my ($type) = @_;
    $type ||= 'build';
    if ($type eq 'plan') {
        my @plan_tools = grep {
            $_->{name} eq 'read_file' ||
            $_->{name} eq 'list_dir'  ||
            $_->{name} eq 'grep'      ||
            $_->{name} eq 'glob'
        } @TOOLS;
        return \@plan_tools;
    }
    # 'build' or any other: all tools EXCEPT invoke_subagent (prevent recursive delegation)
    # and mcp_read_resource (sub-agents omit <available_skills>)
    my @build_tools = grep { $_->{name} ne 'invoke_subagent' && $_->{name} ne 'mcp_read_resource' } @TOOLS;
    return \@build_tools;
}

%UNTRUSTED_OUTPUT_TOOLS = (
    read_file         => 1,
    list_dir          => 1,
    grep              => 1,
    glob              => 1,
    run_shell         => 1,
    fetch_url         => 1,
    invoke_subagent   => 1,
    mcp_read_resource => 1,
);

sub format_tool_result {
    my ($name, $result) = @_;
    $result = '' unless defined $result;
    return $result unless defined $name && ($UNTRUSTED_OUTPUT_TOOLS{$name} || exists $MCP_TOOLS{$name} || $name =~ /^mcp__/);
    if ($result =~ /^\Q<untrusted_tool_output tool="$name">\E\n([\s\S]*)\n<\/untrusted_tool_output>$/) {
        return $result if $1 !~ /<\/(?i:untrusted_tool_output)\b/;
    }

    my $sanitized = $result;
    $sanitized =~ s{<(/(?i:untrusted_tool_output)\b)}{<\\$1}g;
    return "<untrusted_tool_output tool=\"$name\">\n$sanitized\n</untrusted_tool_output>";
}

sub _tool_invoke_subagent {
    my ($input) = @_;
    my $task = $input->{task};
    return "Error: missing required 'task' parameter" unless defined $task && length $task;
    my $subagent_type = defined $input->{subagent_type} ? $input->{subagent_type} : 'build';
    return run_subagent($task, $subagent_type, $input->{model});
}

sub _tool_mcp_read_resource {
    my ($input) = @_;
    return mcp_read_resource($input->{server}, $input->{uri});
}

my %BUILTIN_TOOL_HANDLERS = (
    read_file         => \&_tool_read_file,
    write_file        => \&_tool_write_file,
    edit_file         => \&_tool_edit_file,
    list_dir          => \&_tool_list_dir,
    grep              => \&_tool_grep,
    glob              => \&_tool_glob,
    run_shell         => \&_tool_run_shell,
    fetch_url         => \&_tool_fetch_url,
    invoke_subagent   => \&_tool_invoke_subagent,
    mcp_read_resource => \&_tool_mcp_read_resource,
);

sub run_tool {
    my ($name, $input) = @_;
    $input = {} unless ref($input) eq 'HASH';

    if (exists $input->{_arg_parse_error}) {
        my $err = defined $input->{_arg_parse_error} ? $input->{_arg_parse_error} : 'invalid JSON';
        return "Error: tool arguments for '$name' were truncated or invalid JSON ($err). Please retry the tool call with valid JSON and more concise arguments or smaller chunks.";
    }

    my ($blocked, $hooked_input) = hook_pre_tool_use($name, $input);
    return "Blocked by pre-tool-use hook: $blocked" if defined $blocked;

    my $result = _dispatch_tool($name, $hooked_input);
    return hook_post_tool_use($name, $hooked_input, $result);
}

sub _dispatch_tool {
    my ($name, $input) = @_;
    if (my $handler = $BUILTIN_TOOL_HANDLERS{$name}) {
        return $handler->($input);
    }
    if (exists $MCP_TOOLS{$name} || (defined $name && $name =~ /^mcp__/)) {
        return mcp_execute_tool($name, $input);
    }
    return "Unknown tool: $name";
}
