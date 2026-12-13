# Codebase Signatures & Symbol Index

Quick-reference catalog of function and method signatures, arguments, and return types.

## [`code-agent.pl`](../code-agent.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `env_lookup` | `env_lookup()` | L40 | 64 |
| `parse_context_size` | `parse_context_size()` | L60 | 6 |
| `format_context_size` | `format_context_size()` | L79 | 2 |
| `init_max_tokens` | `init_max_tokens()` | L95 | 2 |
| `get_max_retries` | `get_max_retries()` | L109 | 4 |
| `get_retry_delay` | `get_retry_delay()` | L118 | 4 |
| `init_retry_config` | `init_retry_config()` | L137 | 2 |
| `get_env_file_path` | `get_env_file_path()` | L146 | 10 |
| `load_env_file` | `load_env_file()` | L153 | 2 |
| `normalize_openai_endpoint` | `normalize_openai_endpoint()` | L177 | 2 |
| `save_env_vars` | `save_env_vars()` | L191 | 2 |
| `cursor_hide` | `cursor_hide()` | L259 | 8 |
| `cursor_show` | `cursor_show()` | L265 | 12 |
| `configure_provider` | `configure_provider()` | L332 | 4 |
| `_first_nonempty_param` | `_first_nonempty_param()` | L371 | 16 |
| `resolve_path_param` | `resolve_path_param()` | L380 | 12 |
| `resolve_content_param` | `resolve_content_param()` | L385 | 8 |
| `resolve_command_param` | `resolve_command_param()` | L394 | 4 |
| `_first_positive_int_param` | `_first_positive_int_param()` | L399 | 8 |
| `resolve_timeout_param` | `resolve_timeout_param()` | L414 | 4 |
| `resolve_max_output_param` | `resolve_max_output_param()` | L419 | 4 |
| `_relative_search_path` | `_relative_search_path()` | L424 | 4 |
| `_glob_to_regex` | `_glob_to_regex()` | L438 | 4 |
| `_compile_search_regex` | `_compile_search_regex()` | L492 | 2 |
| `_format_ram` | `_format_ram()` | L521 | 2 |
| `_parse_bash_version` | `_parse_bash_version()` | L534 | 2 |
| `_format_cpu_info` | `_format_cpu_info()` | L548 | 2 |
| `_format_python_versions` | `_format_python_versions()` | L564 | 2 |
| `_detect_os` | `_detect_os()` | L589 | 2 |
| `_detect_host` | `_detect_host()` | L663 | 2 |
| `_detect_cpu_family` | `_detect_cpu_family()` | L671 | 2 |
| `_detect_cpu` | `_detect_cpu()` | L686 | 2 |
| `_detect_ram` | `_detect_ram()` | L730 | 2 |
| `_detect_bash` | `_detect_bash()` | L758 | 2 |
| `_detect_perl` | `_detect_perl()` | L763 | 2 |
| `_detect_python` | `_detect_python()` | L769 | 2 |
| `detect_system_info` | `detect_system_info()` | L825 | 3 |
| `clear_system_info_cache` | `clear_system_info_cache()` | L837 | 0 |
| `get_system_info_file` | `get_system_info_file()` | L857 | 5 |
| `load_system_info` | `load_system_info()` | L869 | 2 |
| `save_system_info` | `save_system_info()` | L892 | 1 |
| `_wrap_cell_text` | `_wrap_cell_text()` | L945 | 2 |
| `format_system_info_table` | `format_system_info_table()` | L972 | 3 |
| `get_default_system_info` | `get_default_system_info()` | L1023 | 6 |
| `get_system_info` | `get_system_info()` | L1035 | 4 |
| `_format_env_shell` | `_format_env_shell()` | L1059 | 2 |
| `_format_env_https` | `_format_env_https()` | L1086 | 2 |
| `_format_env_toolchain` | `_format_env_toolchain()` | L1108 | 2 |
| `format_system_environment_rules` | `format_system_environment_rules()` | L1122 | 2 |
| `get_subagent_base_prompt` | `get_subagent_base_prompt()` | L1272 | 0 |
| `_resolve_prompt_system_info` | `_resolve_prompt_system_info()` | L1278 | 2 |
| `_resolve_prompt_os_cpu` | `_resolve_prompt_os_cpu()` | L1290 | 4 |
| `_resolve_prompt_env_rules` | `_resolve_prompt_env_rules()` | L1302 | 4 |
| `_compose_prompt_rules` | `_compose_prompt_rules()` | L1310 | 4 |
| `_append_project_context` | `_append_project_context()` | L1319 | 4 |
| `build_system_prompt` | `build_system_prompt()` | L1332 | 2 |
| `build_subagent_prompt` | `build_subagent_prompt()` | L1353 | 2 |
| `get_subagent_system_prompt` | `get_subagent_system_prompt()` | L1390 | 2 |
| `get_subagent_initial_prompt` | `get_subagent_initial_prompt()` | L1398 | 2 |
| `get_subagent_countdown_note` | `get_subagent_countdown_note()` | L1404 | 4 |
| `get_subagent_graceful_exit_warning` | `get_subagent_graceful_exit_warning()` | L1409 | 2 |
| `read_agents_file` | `read_agents_file()` | L1428 | 2 |
| `_resolve_context_dirs` | `_resolve_context_dirs()` | L1441 | 4 |
| `_is_same_inode` | `_is_same_inode()` | L1450 | 4 |
| `get_agents_context` | `get_agents_context()` | L1461 | 2 |
| `_clean_yaml_scalar` | `_clean_yaml_scalar()` | L1487 | 2 |
| `_parse_frontmatter_block` | `_parse_frontmatter_block()` | L1499 | 2 |
| `_first_body_summary_line` | `_first_body_summary_line()` | L1524 | 2 |
| `parse_skill_frontmatter` | `parse_skill_frontmatter()` | L1536 | 2 |
| `_scan_skills_dir` | `_scan_skills_dir()` | L1566 | 2 |
| `discover_skills` | `discover_skills()` | L1587 | 2 |
| `_sanitize_skill_field` | `_sanitize_skill_field()` | L1600 | 2 |
| `get_skills_context` | `get_skills_context()` | L1609 | 2 |
| `get_current_datetime_string` | `get_current_datetime_string()` | L1646 | 2 |
| `get_effective_system_prompt` | `get_effective_system_prompt()` | L1658 | 6 |
| `encode` | `encode()` | L1699 | 43 |
| `encode_string` | `encode_string()` | L1728 | 2 |
| `decode` | `decode()` | L1740 | 43 |
| `_skip_ws` | `_skip_ws()` | L1748 | 6 |
| `_decode_value` | `_decode_value()` | L1754 | 6 |
| `_decode_object` | `_decode_object()` | L1790 | 2 |
| `_decode_array` | `_decode_array()` | L1815 | 2 |
| `_decode_string` | `_decode_string()` | L1836 | 4 |
| `_is_tty_active` | `_is_tty_active()` | L1916 | 8 |
| `_has_request_body` | `_has_request_body()` | L1921 | 4 |
| `_read_and_unlink` | `_read_and_unlink()` | L1927 | 6 |
| `_create_secure_tempfile` | `_create_secure_tempfile()` | L1943 | 8 |
| `_write_curl_config` | `_write_curl_config()` | L1961 | 2 |
| `_build_curl_cmd` | `_build_curl_cmd()` | L1990 | 4 |
| `_run_curl_sync` | `_run_curl_sync()` | L1995 | 2 |
| `_exec_curl_child` | `_exec_curl_child()` | L2002 | 2 |
| `_wait_curl_timer` | `_wait_curl_timer()` | L2014 | 2 |
| `_execute_curl` | `_execute_curl()` | L2031 | 2 |
| `_decode_api_response` | `_decode_api_response()` | L2063 | 2 |
| `_is_retryable_error` | `_is_retryable_error()` | L2084 | 2 |
| `_call_api_once` | `_call_api_once()` | L2094 | 2 |
| `call_api` | `call_api()` | L2142 | 12 |
| `quote` | `quote()` | L2169 | 4 |
| `build_headers` | `build_headers()` | L2183 | 6 |
| `build_request` | `build_request()` | L2197 | 6 |
| `_merge_consecutive_anthropic_messages` | `_merge_consecutive_anthropic_messages()` | L2206 | 2 |
| `build_request_anthropic` | `build_request_anthropic()` | L2233 | 2 |
| `build_request_gemini` | `build_request_gemini()` | L2266 | 2 |
| `_clean_gemini_schema` | `_clean_gemini_schema()` | L2317 | 0 |
| `_gemini_thinking_config` | `_gemini_thinking_config()` | L2429 | 2 |
| `_schema_fix_booleans` | `_schema_fix_booleans()` | L2445 | 2 |
| `build_request_openai` | `build_request_openai()` | L2467 | 2 |
| `_merge_consecutive_blocks` | `_merge_consecutive_blocks()` | L2536 | 2 |
| `parse_response` | `parse_response()` | L2557 | 6 |
| `_decode_openai_tool_args` | `_decode_openai_tool_args()` | L2572 | 2 |
| `parse_response_openai` | `parse_response_openai()` | L2588 | 2 |
| `parse_response_anthropic` | `parse_response_anthropic()` | L2619 | 2 |
| `parse_response_gemini` | `parse_response_gemini()` | L2629 | 2 |
| `has_thinking_block` | `has_thinking_block()` | L2684 | 4 |
| `is_response_truncated` | `is_response_truncated()` | L2693 | 2 |
| `extract_api_usage_anthropic` | `extract_api_usage_anthropic()` | L2718 | 2 |
| `extract_api_usage_gemini` | `extract_api_usage_gemini()` | L2730 | 2 |
| `extract_api_usage_openai` | `extract_api_usage_openai()` | L2748 | 2 |
| `extract_api_usage` | `extract_api_usage()` | L2765 | 2 |
| `fetch_models` | `fetch_models()` | L2788 | 2 |
| `_fetch_models_anthropic` | `_fetch_models_anthropic()` | L2820 | 2 |
| `_fetch_models_gemini` | `_fetch_models_gemini()` | L2852 | 2 |
| `_fetch_models_openai` | `_fetch_models_openai()` | L2895 | 2 |
| `gemini_key_setup` | `gemini_key_setup()` | L2943 | 2 |
| `_validate_gemini_key` | `_validate_gemini_key()` | L3030 | 0 |
| `_maybe_save_gemini_key` | `_maybe_save_gemini_key()` | L3066 | 0 |
| `_normalize_models` | `_normalize_models()` | L3109 | 2 |
| `_select_model_nontty` | `_select_model_nontty()` | L3126 | 2 |
| `_read_menu_key` | `_read_menu_key()` | L3150 | 4 |
| `_render_menu_lines` | `_render_menu_lines()` | L3208 | 2 |
| `select_model_interactive` | `select_model_interactive()` | L3249 | 2 |
| `get_sessions_dir` | `get_sessions_dir()` | L3386 | 18 |
| `get_max_saved_sessions` | `get_max_saved_sessions()` | L3394 | 2 |
| `is_valid_session_id` | `is_valid_session_id()` | L3402 | 10 |
| `atomic_write_file` | `atomic_write_file()` | L3412 | 4 |
| `_read_file_utf8` | `_read_file_utf8()` | L3446 | 6 |
| `_count_user_turns_from_messages` | `_count_user_turns_from_messages()` | L3455 | 2 |
| `_extract_session_index_entry` | `_extract_session_index_entry()` | L3478 | 4 |
| `save_sessions_index` | `save_sessions_index()` | L3497 | 6 |
| `rebuild_sessions_index` | `rebuild_sessions_index()` | L3506 | 2 |
| `load_sessions_index` | `load_sessions_index()` | L3542 | 10 |
| `_prune_old_sessions` | `_prune_old_sessions()` | L3561 | 2 |
| `save_session` | `save_session()` | L3578 | 10 |
| `load_session` | `load_session()` | L3644 | 6 |
| `delete_session` | `delete_session()` | L3660 | 2 |
| `list_sessions` | `list_sessions()` | L3677 | 0 |
| `_resolve_result` | `_resolve_result()` | L3703 | 2 |
| `resolve_session_id` | `resolve_session_id()` | L3715 | 6 |
| `get_current_model` | `get_current_model()` | L3783 | 2 |
| `get_current_provider` | `get_current_provider()` | L3787 | 2 |
| `get_current_api_url` | `get_current_api_url()` | L3791 | 2 |
| `get_auto_mode` | `get_auto_mode()` | L3795 | 2 |
| `set_auto_mode` | `set_auto_mode()` | L3799 | 4 |
| `get_max_tokens` | `get_max_tokens()` | L3805 | 2 |
| `set_max_tokens` | `set_max_tokens()` | L3809 | 2 |
| `_default_session_stats` | `_default_session_stats()` | L3820 | 6 |
| `get_session_stats` | `get_session_stats()` | L3835 | 14 |
| `record_session_api_usage` | `record_session_api_usage()` | L3845 | 4 |
| `record_session_tool_call` | `record_session_tool_call()` | L3864 | 4 |
| `record_session_subagent_call` | `record_session_subagent_call()` | L3877 | 2 |
| `generate_session_id` | `generate_session_id()` | L3887 | 4 |
| `init_session` | `init_session()` | L3906 | 6 |
| `get_current_session` | `get_current_session()` | L3927 | 4 |
| `archive_session` | `archive_session()` | L3932 | 2 |
| `handle_new_command` | `handle_new_command()` | L3940 | 2 |
| `show_help` | `show_help()` | L3954 | 2 |
| `handle_ctx_command` | `handle_ctx_command()` | L3976 | 2 |
| `handle_auto_command` | `handle_auto_command()` | L4001 | 2 |
| `handle_manual_command` | `handle_manual_command()` | L4009 | 2 |
| `handle_models_command` | `handle_models_command()` | L4017 | 2 |
| `handle_stats_command` | `handle_stats_command()` | L4044 | 2 |
| `handle_sysinfo_command` | `handle_sysinfo_command()` | L4059 | 2 |
| `compact_tool_result_content` | `compact_tool_result_content()` | L4074 | 2 |
| `estimate_session_chars` | `estimate_session_chars()` | L4130 | 4 |
| `_find_user_turn_indices` | `_find_user_turn_indices()` | L4156 | 4 |
| `count_user_turns` | `count_user_turns()` | L4182 | 6 |
| `count_assistant_turns` | `count_assistant_turns()` | L4190 | 2 |
| `compact_session_history` | `compact_session_history()` | L4203 | 4 |
| `auto_compact_session_if_needed` | `auto_compact_session_if_needed()` | L4265 | 2 |
| `handle_compact_command` | `handle_compact_command()` | L4290 | 2 |
| `_sanitize_session_title` | `_sanitize_session_title()` | L4317 | 6 |
| `sanitize_session_title` | `sanitize_session_title()` | L4331 | 0 |
| `_generate_fallback_title` | `_generate_fallback_title()` | L4335 | 2 |
| `_extract_first_user_prompt` | `_extract_first_user_prompt()` | L4346 | 2 |
| `_has_assistant_message` | `_has_assistant_message()` | L4365 | 2 |
| `generate_and_set_session_title` | `generate_and_set_session_title()` | L4374 | 4 |
| `generate_session_title` | `generate_session_title()` | L4446 | 0 |
| `switch_to_session` | `switch_to_session()` | L4450 | 4 |
| `delete_session_command` | `delete_session_command()` | L4495 | 2 |
| `handle_session_command` | `handle_session_command()` | L4527 | 2 |
| `_normalize_path` | `_normalize_path()` | L4560 | 2 |
| `get_recent_sessions` | `get_recent_sessions()` | L4567 | 2 |
| `_format_session_menu_row` | `_format_session_menu_row()` | L4601 | 4 |
| `select_session_nontty` | `select_session_nontty()` | L4634 | 2 |
| `_render_session_menu_lines` | `_render_session_menu_lines()` | L4682 | 2 |
| `select_session_interactive` | `select_session_interactive()` | L4751 | 2 |
| `handle_sessions_command` | `handle_sessions_command()` | L4889 | 2 |
| `get_hooks_dir` | `get_hooks_dir()` | L4962 | 2 |
| `hook_script_path` | `hook_script_path()` | L4969 | 2 |
| `hook_warn` | `hook_warn()` | L4975 | 2 |
| `_hook_timeout` | `_hook_timeout()` | L4980 | 2 |
| `_hook_disabled` | `_hook_disabled()` | L4985 | 2 |
| `_hook_stat_problem` | `_hook_stat_problem()` | L4992 | 2 |
| `_hook_unsafe_reason` | `_hook_unsafe_reason()` | L4999 | 2 |
| `hook_path_is_safe` | `hook_path_is_safe()` | L5013 | 2 |
| `_hook_build_payload` | `_hook_build_payload()` | L5020 | 2 |
| `_hook_env` | `_hook_env()` | L5039 | 2 |
| `_hook_write_file` | `_hook_write_file()` | L5053 | 2 |
| `_hook_slurp` | `_hook_slurp()` | L5061 | 2 |
| `_hook_exec_child` | `_hook_exec_child()` | L5077 | 2 |
| `_hook_wait` | `_hook_wait()` | L5088 | 2 |
| `_hook_collect` | `_hook_collect()` | L5101 | 2 |
| `_hook_spawn_and_wait` | `_hook_spawn_and_wait()` | L5112 | 2 |
| `_hook_run_process` | `_hook_run_process()` | L5126 | 2 |
| `_hook_new_result` | `_hook_new_result()` | L5136 | 6 |
| `_hook_add_warning` | `_hook_add_warning()` | L5145 | 8 |
| `_hook_error_result` | `_hook_error_result()` | L5150 | 4 |
| `_hook_clean_context` | `_hook_clean_context()` | L5159 | 2 |
| `_hook_trim` | `_hook_trim()` | L5168 | 4 |
| `_hook_apply_block` | `_hook_apply_block()` | L5177 | 2 |
| `_hook_apply_fields` | `_hook_apply_fields()` | L5201 | 2 |
| `_hook_parse_stdout` | `_hook_parse_stdout()` | L5213 | 2 |
| `_hook_parse_result` | `_hook_parse_result()` | L5221 | 2 |
| `_hook_skipped` | `_hook_skipped()` | L5243 | 2 |
| `_hook_execute` | `_hook_execute()` | L5251 | 2 |
| `run_hook` | `run_hook()` | L5261 | 10 |
| `hook_pre_tool_use` | `hook_pre_tool_use()` | L5275 | 2 |
| `hook_post_tool_use` | `hook_post_tool_use()` | L5285 | 2 |
| `hook_user_prompt_submit` | `hook_user_prompt_submit()` | L5297 | 2 |
| `_hook_in_subagent` | `_hook_in_subagent()` | L5307 | 4 |
| `hook_session_start` | `hook_session_start()` | L5311 | 8 |
| `hook_session_end` | `hook_session_end()` | L5321 | 8 |
| `_ensure_parent_dir` | `_ensure_parent_dir()` | L5332 | 2 |
| `_slice_file_lines` | `_slice_file_lines()` | L5344 | 2 |
| `_tool_read_file` | `_tool_read_file()` | L5355 | 0 |
| `_tool_write_file` | `_tool_write_file()` | L5370 | 0 |
| `_count_substring_occurrences` | `_count_substring_occurrences()` | L5387 | 2 |
| `_edit_file_by_target` | `_edit_file_by_target()` | L5398 | 2 |
| `_expected_line_slice` | `_expected_line_slice()` | L5422 | 2 |
| `_compute_relocated_range` | `_compute_relocated_range()` | L5430 | 2 |
| `_relocate_target_lines` | `_relocate_target_lines()` | L5440 | 2 |
| `_validate_edit_line_bounds` | `_validate_edit_line_bounds()` | L5463 | 2 |
| `_apply_line_edit` | `_apply_line_edit()` | L5472 | 2 |
| `_edit_file_by_range` | `_edit_file_by_range()` | L5489 | 2 |
| `_tool_edit_file` | `_tool_edit_file()` | L5509 | 0 |
| `_tool_list_dir` | `_tool_list_dir()` | L5529 | 0 |
| `_grep_scan_file` | `_grep_scan_file()` | L5547 | 2 |
| `_tool_grep` | `_tool_grep()` | L5573 | 0 |
| `_tool_glob` | `_tool_glob()` | L5653 | 0 |
| `_shell_hires_time` | `_shell_hires_time()` | L5706 | 4 |
| `_kill_process_tree` | `_kill_process_tree()` | L5710 | 4 |
| `_truncate_output` | `_truncate_output()` | L5722 | 4 |
| `_slurp_temp_output` | `_slurp_temp_output()` | L5738 | 2 |
| `_execute_shell_fallback` | `_execute_shell_fallback()` | L5756 | 2 |
| `_execute_shell_command` | `_execute_shell_command()` | L5780 | 2 |
| `_tool_run_shell` | `_tool_run_shell()` | L5829 | 0 |
| `_tool_fetch_url` | `_tool_fetch_url()` | L5849 | 0 |
| `confirm` | `confirm()` | L6069 | 8 |
| `confirm_tool` | `confirm_tool()` | L6076 | 14 |
| `get_subagent_tools` | `get_subagent_tools()` | L6085 | 2 |
| `format_tool_result` | `format_tool_result()` | L6114 | 6 |
| `_tool_invoke_subagent` | `_tool_invoke_subagent()` | L6127 | 0 |
| `_tool_mcp_read_resource` | `_tool_mcp_read_resource()` | L6135 | 0 |
| `run_tool` | `run_tool()` | L6153 | 4 |
| `_dispatch_tool` | `_dispatch_tool()` | L6169 | 2 |
| `_normalize_subagent_type` | `_normalize_subagent_type()` | L6184 | 2 |
| `_resolve_subagent_model` | `_resolve_subagent_model()` | L6189 | 2 |
| `_extract_subagent_turn_blocks` | `_extract_subagent_turn_blocks()` | L6202 | 2 |
| `_build_subagent_continuation_prompt` | `_build_subagent_continuation_prompt()` | L6217 | 2 |
| `_execute_subagent_tool_call` | `_execute_subagent_tool_call()` | L6224 | 2 |
| `_run_subagent_tool_calls` | `_run_subagent_tool_calls()` | L6236 | 2 |
| `_handle_subagent_error` | `_handle_subagent_error()` | L6260 | 2 |
| `_fetch_subagent_turn` | `_fetch_subagent_turn()` | L6268 | 2 |
| `_finalize_subagent_text` | `_finalize_subagent_text()` | L6288 | 2 |
| `_format_subagent_max_turns_summary` | `_format_subagent_max_turns_summary()` | L6294 | 2 |
| `_can_continue_subagent` | `_can_continue_subagent()` | L6300 | 2 |
| `_inject_subagent_turn_warning` | `_inject_subagent_turn_warning()` | L6308 | 2 |
| `run_subagent` | `run_subagent()` | L6316 | 2 |
| `get_mcp_config_path` | `get_mcp_config_path()` | L6400 | 4 |
| `_normalize_mcp_headers` | `_normalize_mcp_headers()` | L6421 | 2 |
| `parse_mcp_config` | `parse_mcp_config()` | L6446 | 2 |
| `mcp_read_file` | `mcp_read_file()` | L6494 | 2 |
| `load_mcp_config` | `load_mcp_config()` | L6511 | 4 |
| `save_mcp_config` | `save_mcp_config()` | L6564 | 4 |
| `_mcp_client_info` | `_mcp_client_info()` | L6616 | 4 |
| `mcp_build_meta` | `mcp_build_meta()` | L6624 | 4 |
| `_mcp_should_attach_meta` | `_mcp_should_attach_meta()` | L6637 | 2 |
| `mcp_build_request` | `mcp_build_request()` | L6650 | 18 |
| `mcp_build_notification` | `mcp_build_notification()` | L6673 | 2 |
| `mcp_build_discover_request` | `mcp_build_discover_request()` | L6686 | 2 |
| `mcp_build_init_request` | `mcp_build_init_request()` | L6696 | 2 |
| `mcp_build_init_notification` | `mcp_build_init_notification()` | L6712 | 2 |
| `mcp_build_tools_list_request` | `mcp_build_tools_list_request()` | L6717 | 0 |
| `mcp_build_tools_call_request` | `mcp_build_tools_call_request()` | L6724 | 2 |
| `mcp_build_tasks_get_request` | `mcp_build_tasks_get_request()` | L6733 | 2 |
| `mcp_build_tasks_cancel_request` | `mcp_build_tasks_cancel_request()` | L6740 | 2 |
| `mcp_build_tasks_update_request` | `mcp_build_tasks_update_request()` | L6747 | 2 |
| `mcp_build_skills_list_request` | `mcp_build_skills_list_request()` | L6756 | 0 |
| `mcp_build_resources_read_request` | `mcp_build_resources_read_request()` | L6763 | 2 |
| `_mcp_extract_sse_data` | `_mcp_extract_sse_data()` | L6770 | 4 |
| `mcp_parse_response` | `mcp_parse_response()` | L6787 | 0 |
| `mcp_normalize_tool_schema` | `mcp_normalize_tool_schema()` | L6826 | 2 |
| `mcp_normalize_tool` | `mcp_normalize_tool()` | L6851 | 2 |
| `_mcp_get_curl` | `_mcp_get_curl()` | L6881 | 2 |
| `_mcp_get_cacert` | `_mcp_get_cacert()` | L6890 | 2 |
| `_mcp_quote` | `_mcp_quote()` | L6899 | 0 |
| `_mcp_protocol_version` | `_mcp_protocol_version()` | L6906 | 2 |
| `_mcp_prepare_headers` | `_mcp_prepare_headers()` | L6915 | 2 |
| `_mcp_write_curl_config` | `_mcp_write_curl_config()` | L6942 | 2 |
| `_mcp_extract_session_id` | `_mcp_extract_session_id()` | L6966 | 2 |
| `_mcp_format_result` | `_mcp_format_result()` | L6985 | 2 |
| `mcp_http_post` | `mcp_http_post()` | L7056 | 12 |
| `mcp_unregister_server_tools` | `mcp_unregister_server_tools()` | L7216 | 4 |
| `mcp_unregister_server_skills` | `mcp_unregister_server_skills()` | L7245 | 4 |
| `mcp_disconnect_server` | `mcp_disconnect_server()` | L7257 | 4 |
| `_mcp_fetch_paginated` | `_mcp_fetch_paginated()` | L7271 | 4 |
| `_mcp_fetch_server_tools` | `_mcp_fetch_server_tools()` | L7301 | 2 |
| `_mcp_cap_enabled` | `_mcp_cap_enabled()` | L7306 | 2 |
| `_mcp_server_supports_skills` | `_mcp_server_supports_skills()` | L7314 | 2 |
| `_mcp_fetch_server_skills` | `_mcp_fetch_server_skills()` | L7334 | 2 |
| `_mcp_extract_error_msg` | `_mcp_extract_error_msg()` | L7339 | 14 |
| `_mcp_apply_handshake_metadata` | `_mcp_apply_handshake_metadata()` | L7348 | 4 |
| `_mcp_is_discover_unsupported` | `_mcp_is_discover_unsupported()` | L7366 | 2 |
| `_mcp_handshake_1x` | `_mcp_handshake_1x()` | L7384 | 2 |
| `_mcp_handshake` | `_mcp_handshake()` | L7402 | 2 |
| `mcp_connect_server` | `mcp_connect_server()` | L7425 | 6 |
| `_mcp_format_content_item` | `_mcp_format_content_item()` | L7502 | 2 |
| `mcp_format_call_result` | `mcp_format_call_result()` | L7529 | 6 |
| `_mcp_poll_interval_sec` | `_mcp_poll_interval_sec()` | L7563 | 2 |
| `_mcp_format_task_terminal` | `_mcp_format_task_terminal()` | L7573 | 2 |
| `_mcp_coerce_elicit_value` | `_mcp_coerce_elicit_value()` | L7596 | 2 |
| `_mcp_prompt_form_field` | `_mcp_prompt_form_field()` | L7622 | 2 |
| `_mcp_elicit_form` | `_mcp_elicit_form()` | L7653 | 2 |
| `_mcp_elicit_url` | `_mcp_elicit_url()` | L7673 | 2 |
| `mcp_handle_elicitation` | `mcp_handle_elicitation()` | L7688 | 2 |
| `_mcp_poll_task` | `_mcp_poll_task()` | L7709 | 2 |
| `mcp_execute_tool` | `mcp_execute_tool()` | L7752 | 2 |
| `_mcp_format_resource_result` | `_mcp_format_resource_result()` | L7794 | 2 |
| `mcp_read_resource` | `mcp_read_resource()` | L7818 | 2 |
| `mcp_init_all` | `mcp_init_all()` | L7852 | 2 |
| `_mcp_cmd_help` | `_mcp_cmd_help()` | L7870 | 2 |
| `_mcp_format_server_proto` | `_mcp_format_server_proto()` | L7882 | 2 |
| `_mcp_format_named_count` | `_mcp_format_named_count()` | L7892 | 2 |
| `_mcp_cmd_list` | `_mcp_cmd_list()` | L7901 | 2 |
| `_mcp_cmd_add` | `_mcp_cmd_add()` | L7930 | 2 |
| `_mcp_cmd_remove` | `_mcp_cmd_remove()` | L7987 | 2 |
| `_mcp_cmd_refresh` | `_mcp_cmd_refresh()` | L8010 | 2 |
| `_mcp_cmd_skills` | `_mcp_cmd_skills()` | L8030 | 2 |
| `handle_mcp_command` | `handle_mcp_command()` | L8052 | 2 |
| `_has_hires_time` | `_has_hires_time()` | L8090 | 2 |
| `_hires_time` | `_hires_time()` | L8091 | 4 |
| `_debug_log` | `_debug_log()` | L8099 | 6 |
| `_utf8_char_len` | `_utf8_char_len()` | L8122 | 2 |
| `_char_width` | `_char_width()` | L8133 | 6 |
| `_display_width_chars` | `_display_width_chars()` | L8146 | 6 |
| `_display_width` | `_display_width()` | L8154 | 0 |
| `_term_size` | `_term_size()` | L8172 | 6 |
| `_is_cached_term_valid` | `_is_cached_term_valid()` | L8194 | 2 |
| `_read_cpr_number` | `_read_cpr_number()` | L8198 | 2 |
| `_query_cursor_pos` | `_query_cursor_pos()` | L8222 | 4 |
| `_query_cursor_row` | `_query_cursor_row()` | L8262 | 4 |
| `_probe_terminal_size` | `_probe_terminal_size()` | L8278 | 2 |
| `_is_legacy_darwin` | `_is_legacy_darwin()` | L8310 | 2 |
| `_should_probe_terminal_size` | `_should_probe_terminal_size()` | L8322 | 2 |
| `_resolve_terminal_geometry` | `_resolve_terminal_geometry()` | L8331 | 2 |
| `_walk_position` | `_walk_position()` | L8361 | 2 |
| `read_line_interactive` | `read_line_interactive()` | L8391 | 10 |
| `read_secret_or_cancel` | `read_secret_or_cancel()` | L8743 | 4 |
| `read_line_or_cancel` | `read_line_or_cancel()` | L8750 | 2 |
| `_read_prompt_or_cancel` | `_read_prompt_or_cancel()` | L8755 | 4 |
| `_visible_width` | `_visible_width()` | L8808 | 8 |
| `_get_markdown_term_cols` | `_get_markdown_term_cols()` | L8817 | 2 |
| `_sum_widths` | `_sum_widths()` | L8831 | 2 |
| `_lock_narrow_columns` | `_lock_narrow_columns()` | L8838 | 2 |
| `_balance_col_remainder` | `_balance_col_remainder()` | L8858 | 2 |
| `_distribute_wide_columns` | `_distribute_wide_columns()` | L8887 | 2 |
| `_allocate_table_col_widths` | `_allocate_table_col_widths()` | L8902 | 2 |
| `_update_active_sgr` | `_update_active_sgr()` | L8918 | 2 |
| `_break_long_token` | `_break_long_token()` | L8928 | 2 |
| `_wrap_words_raw` | `_wrap_words_raw()` | L8957 | 2 |
| `_wrap_table_cell` | `_wrap_table_cell()` | L8996 | 4 |
| `_split_table_row` | `_split_table_row()` | L9014 | 2 |
| `_parse_table_alignment` | `_parse_table_alignment()` | L9022 | 2 |
| `_align_cell` | `_align_cell()` | L9041 | 4 |
| `_format_table_row_cells` | `_format_table_row_cells()` | L9058 | 2 |
| `_render_wrapped_grid_row` | `_render_wrapped_grid_row()` | L9074 | 2 |
| `_collect_table_metrics` | `_collect_table_metrics()` | L9096 | 2 |
| `_resolve_card_headers` | `_resolve_card_headers()` | L9113 | 2 |
| `_render_markdown_table_cards` | `_render_markdown_table_cards()` | L9125 | 2 |
| `_max_row_cols` | `_max_row_cols()` | L9155 | 2 |
| `_assemble_grid_table` | `_assemble_grid_table()` | L9164 | 2 |
| `_render_markdown_table` | `_render_markdown_table()` | L9179 | 2 |
| `_md_color` | `_md_color()` | L9202 | 18 |
| `_format_link_span` | `_format_link_span()` | L9207 | 2 |
| `format_inline_markdown` | `format_inline_markdown()` | L9215 | 10 |
| `_format_header_line` | `_format_header_line()` | L9252 | 2 |
| `_format_blockquote_line` | `_format_blockquote_line()` | L9271 | 2 |
| `_format_list_line` | `_format_list_line()` | L9282 | 2 |
| `_format_block_line` | `_format_block_line()` | L9307 | 2 |
| `_format_code_block_line` | `_format_code_block_line()` | L9336 | 0 |
| `_format_code_fence_header` | `_format_code_fence_header()` | L9343 | 2 |
| `_flush_markdown_table_buf` | `_flush_markdown_table_buf()` | L9351 | 2 |
| `render_markdown` | `render_markdown()` | L9358 | 4 |
| `_init_standalone_markdown_colors` | `_init_standalone_markdown_colors()` | L9392 | 0 |
| `extract_basename` | `extract_basename()` | L9435 | 6 |
| `truncate_text` | `truncate_text()` | L9446 | 14 |
| `_format_line_range` | `_format_line_range()` | L9461 | 4 |
| `_summary_file_base` | `_summary_file_base()` | L9476 | 6 |
| `_summary_read_file` | `_summary_read_file()` | L9482 | 0 |
| `_summary_write_file` | `_summary_write_file()` | L9488 | 0 |
| `_summary_edit_file` | `_summary_edit_file()` | L9496 | 0 |
| `_summary_run_shell` | `_summary_run_shell()` | L9506 | 0 |
| `_summary_list_dir` | `_summary_list_dir()` | L9512 | 0 |
| `_summary_pattern_and_path` | `_summary_pattern_and_path()` | L9518 | 4 |
| `_summary_grep` | `_summary_grep()` | L9528 | 0 |
| `_summary_glob` | `_summary_glob()` | L9529 | 0 |
| `_format_subagent_tag` | `_format_subagent_tag()` | L9531 | 4 |
| `_summary_invoke_subagent` | `_summary_invoke_subagent()` | L9536 | 0 |
| `_summary_fetch_url` | `_summary_fetch_url()` | L9546 | 0 |
| `_summary_generic_tool` | `_summary_generic_tool()` | L9552 | 0 |
| `format_tool_summary` | `format_tool_summary()` | L9576 | 4 |
| `format_tool_call` | `format_tool_call()` | L9586 | 2 |
| `tool_call_gap` | `tool_call_gap()` | L9596 | 2 |
| `format_thinking_status` | `format_thinking_status()` | L9601 | 4 |
| `finalize_thinking_line` | `finalize_thinking_line()` | L9611 | 2 |
| `clear_thinking_line` | `clear_thinking_line()` | L9616 | 6 |
| `_can_show_startup_status` | `_can_show_startup_status()` | L9623 | 6 |
| `_format_startup_status_line` | `_format_startup_status_line()` | L9631 | 4 |
| `startup_status_step` | `startup_status_step()` | L9638 | 4 |
| `startup_status_update_last` | `startup_status_update_last()` | L9647 | 2 |
| `startup_status_clear` | `startup_status_clear()` | L9656 | 2 |
| `format_retry_status` | `format_retry_status()` | L9668 | 2 |
| `format_subagent_start` | `format_subagent_start()` | L9677 | 2 |
| `format_subagent_tool_call` | `format_subagent_tool_call()` | L9687 | 2 |
| `format_subagent_finish` | `format_subagent_finish()` | L9696 | 4 |
| `slow_print` | `slow_print()` | L9706 | 2 |
| `show_banner` | `show_banner()` | L9724 | 2 |
| `format_duration` | `format_duration()` | L9795 | 2 |
| `format_number_comma` | `format_number_comma()` | L9817 | 8 |
| `_format_stats_header` | `_format_stats_header()` | L9830 | 2 |
| `_format_stats_activity` | `_format_stats_activity()` | L9857 | 2 |
| `_format_stats_tokens` | `_format_stats_tokens()` | L9877 | 2 |
| `_format_stats_tools` | `_format_stats_tools()` | L9902 | 2 |
| `_format_stats_compaction` | `_format_stats_compaction()` | L9924 | 2 |
| `format_session_stats` | `format_session_stats()` | L9939 | 2 |
| `_extract_message_text_preview` | `_extract_message_text_preview()` | L9957 | 2 |
| `_find_recent_session_exchanges` | `_find_recent_session_exchanges()` | L9984 | 2 |
| `format_session_resume_summary` | `format_session_resume_summary()` | L10027 | 4 |
| `handle_openai_switch` | `handle_openai_switch()` | L10078 | 2 |
| `parse_cli_args` | `parse_cli_args()` | L10163 | 2 |
| `init_startup_session` | `init_startup_session()` | L10187 | 2 |
| `init_application` | `init_application()` | L10221 | 0 |

## [`examples/hooks/post-tool-use.pl`](../examples/hooks/post-tool-use.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `read_record` | `read_record()` | L36 | 1 |
| `scalar_or_empty` | `scalar_or_empty()` | L43 | 1 |
| `record_from_data` | `record_from_data()` | L45 | 1 |
| `record_from_regex` | `record_from_regex()` | L58 | 1 |
| `json_string` | `json_string()` | L71 | 1 |
| `redact` | `redact()` | L83 | 1 |
| `json_quote` | `json_quote()` | L93 | 1 |
| `format_line` | `format_line()` | L101 | 1 |
| `log_path` | `log_path()` | L120 | 1 |
| `prepare_log` | `prepare_log()` | L126 | 1 |
| `append_line` | `append_line()` | L140 | 1 |

## [`examples/hooks/pre-tool-use.pl`](../examples/hooks/pre-tool-use.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `shell_commands` | `shell_commands()` | L33 | 1 |
| `decode_with_json_pp` | `decode_with_json_pp()` | L40 | 1 |
| `commands_from_data` | `commands_from_data()` | L46 | 1 |
| `commands_from_regex` | `commands_from_regex()` | L54 | 1 |
| `json_string_values` | `json_string_values()` | L62 | 1 |
| `json_unescape` | `json_unescape()` | L71 | 1 |
| `normalise` | `normalise()` | L83 | 1 |
| `dangerous_reason` | `dangerous_reason()` | L96 | 1 |
| `command_words` | `command_words()` | L120 | 1 |
| `segment_reason` | `segment_reason()` | L126 | 1 |

## [`examples/hooks/user-prompt-submit.pl`](../examples/hooks/user-prompt-submit.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `extract_prompt` | `extract_prompt()` | L28 | 1 |

## [`scripts/check_line_limit.pl`](../scripts/check_line_limit.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `count_lines` | `count_lines()` | L55 | 1 |

## [`scripts/check_minimum_version.pl`](../scripts/check_minimum_version.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `normalize_version` | `normalize_version()` | L93 | 2 |
| `static_check_file` | `static_check_file()` | L110 | 1 |

## [`scripts/detect_system_info.pl`](../scripts/detect_system_info.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `print_usage` | `print_usage()` | L24 | 1 |
| `run_cli` | `run_cli()` | L40 | 0 |

## [`src/header.pl`](../src/header.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `env_lookup` | `env_lookup()` | L39 | 64 |
| `parse_context_size` | `parse_context_size()` | L59 | 6 |
| `format_context_size` | `format_context_size()` | L78 | 2 |
| `init_max_tokens` | `init_max_tokens()` | L94 | 2 |
| `get_max_retries` | `get_max_retries()` | L108 | 4 |
| `get_retry_delay` | `get_retry_delay()` | L117 | 4 |
| `init_retry_config` | `init_retry_config()` | L136 | 2 |
| `get_env_file_path` | `get_env_file_path()` | L145 | 10 |
| `load_env_file` | `load_env_file()` | L152 | 2 |
| `normalize_openai_endpoint` | `normalize_openai_endpoint()` | L176 | 2 |
| `save_env_vars` | `save_env_vars()` | L190 | 2 |
| `cursor_hide` | `cursor_hide()` | L258 | 8 |
| `cursor_show` | `cursor_show()` | L264 | 12 |
| `configure_provider` | `configure_provider()` | L331 | 4 |

## [`src/hooks.pl`](../src/hooks.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `get_hooks_dir` | `get_hooks_dir()` | L32 | 2 |
| `hook_script_path` | `hook_script_path()` | L39 | 2 |
| `hook_warn` | `hook_warn()` | L45 | 2 |
| `_hook_timeout` | `_hook_timeout()` | L50 | 2 |
| `_hook_disabled` | `_hook_disabled()` | L55 | 2 |
| `_hook_stat_problem` | `_hook_stat_problem()` | L62 | 2 |
| `_hook_unsafe_reason` | `_hook_unsafe_reason()` | L69 | 2 |
| `hook_path_is_safe` | `hook_path_is_safe()` | L83 | 2 |
| `_hook_build_payload` | `_hook_build_payload()` | L90 | 2 |
| `_hook_env` | `_hook_env()` | L109 | 2 |
| `_hook_write_file` | `_hook_write_file()` | L123 | 2 |
| `_hook_slurp` | `_hook_slurp()` | L131 | 2 |
| `_hook_exec_child` | `_hook_exec_child()` | L147 | 2 |
| `_hook_wait` | `_hook_wait()` | L158 | 2 |
| `_hook_collect` | `_hook_collect()` | L171 | 2 |
| `_hook_spawn_and_wait` | `_hook_spawn_and_wait()` | L182 | 2 |
| `_hook_run_process` | `_hook_run_process()` | L196 | 2 |
| `_hook_new_result` | `_hook_new_result()` | L206 | 6 |
| `_hook_add_warning` | `_hook_add_warning()` | L215 | 8 |
| `_hook_error_result` | `_hook_error_result()` | L220 | 4 |
| `_hook_clean_context` | `_hook_clean_context()` | L229 | 2 |
| `_hook_trim` | `_hook_trim()` | L238 | 4 |
| `_hook_apply_block` | `_hook_apply_block()` | L247 | 2 |
| `_hook_apply_fields` | `_hook_apply_fields()` | L271 | 2 |
| `_hook_parse_stdout` | `_hook_parse_stdout()` | L283 | 2 |
| `_hook_parse_result` | `_hook_parse_result()` | L291 | 2 |
| `_hook_skipped` | `_hook_skipped()` | L313 | 2 |
| `_hook_execute` | `_hook_execute()` | L321 | 2 |
| `run_hook` | `run_hook()` | L331 | 10 |
| `hook_pre_tool_use` | `hook_pre_tool_use()` | L345 | 2 |
| `hook_post_tool_use` | `hook_post_tool_use()` | L355 | 2 |
| `hook_user_prompt_submit` | `hook_user_prompt_submit()` | L367 | 2 |
| `_hook_in_subagent` | `_hook_in_subagent()` | L377 | 4 |
| `hook_session_start` | `hook_session_start()` | L381 | 8 |
| `hook_session_end` | `hook_session_end()` | L391 | 8 |

## [`src/json.pl`](../src/json.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `encode` | `encode()` | L7 | 43 |
| `encode_string` | `encode_string()` | L36 | 2 |
| `decode` | `decode()` | L48 | 43 |
| `_skip_ws` | `_skip_ws()` | L56 | 6 |
| `_decode_value` | `_decode_value()` | L62 | 6 |
| `_decode_object` | `_decode_object()` | L98 | 2 |
| `_decode_array` | `_decode_array()` | L123 | 2 |
| `_decode_string` | `_decode_string()` | L144 | 4 |

## [`src/main.pl`](../src/main.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `handle_openai_switch` | `handle_openai_switch()` | L3 | 2 |
| `parse_cli_args` | `parse_cli_args()` | L88 | 2 |
| `init_startup_session` | `init_startup_session()` | L112 | 2 |
| `init_application` | `init_application()` | L146 | 0 |

## [`src/markdown.pl`](../src/markdown.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_md_color` | `_md_color()` | L3 | 18 |
| `_format_link_span` | `_format_link_span()` | L8 | 2 |
| `format_inline_markdown` | `format_inline_markdown()` | L16 | 10 |
| `_format_header_line` | `_format_header_line()` | L53 | 2 |
| `_format_blockquote_line` | `_format_blockquote_line()` | L72 | 2 |
| `_format_list_line` | `_format_list_line()` | L83 | 2 |
| `_format_block_line` | `_format_block_line()` | L108 | 2 |
| `_format_code_block_line` | `_format_code_block_line()` | L137 | 0 |
| `_format_code_fence_header` | `_format_code_fence_header()` | L144 | 2 |
| `_flush_markdown_table_buf` | `_flush_markdown_table_buf()` | L152 | 2 |
| `render_markdown` | `render_markdown()` | L159 | 4 |
| `_init_standalone_markdown_colors` | `_init_standalone_markdown_colors()` | L193 | 0 |

## [`src/markdown_table.pl`](../src/markdown_table.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_visible_width` | `_visible_width()` | L3 | 8 |
| `_get_markdown_term_cols` | `_get_markdown_term_cols()` | L12 | 2 |
| `_sum_widths` | `_sum_widths()` | L26 | 2 |
| `_lock_narrow_columns` | `_lock_narrow_columns()` | L33 | 2 |
| `_balance_col_remainder` | `_balance_col_remainder()` | L53 | 2 |
| `_distribute_wide_columns` | `_distribute_wide_columns()` | L82 | 2 |
| `_allocate_table_col_widths` | `_allocate_table_col_widths()` | L97 | 2 |
| `_update_active_sgr` | `_update_active_sgr()` | L113 | 2 |
| `_break_long_token` | `_break_long_token()` | L123 | 2 |
| `_wrap_words_raw` | `_wrap_words_raw()` | L152 | 2 |
| `_wrap_table_cell` | `_wrap_table_cell()` | L191 | 4 |
| `_split_table_row` | `_split_table_row()` | L209 | 2 |
| `_parse_table_alignment` | `_parse_table_alignment()` | L217 | 2 |
| `_align_cell` | `_align_cell()` | L236 | 4 |
| `_format_table_row_cells` | `_format_table_row_cells()` | L253 | 2 |
| `_render_wrapped_grid_row` | `_render_wrapped_grid_row()` | L269 | 2 |
| `_collect_table_metrics` | `_collect_table_metrics()` | L291 | 2 |
| `_resolve_card_headers` | `_resolve_card_headers()` | L308 | 2 |
| `_render_markdown_table_cards` | `_render_markdown_table_cards()` | L320 | 2 |
| `_max_row_cols` | `_max_row_cols()` | L350 | 2 |
| `_assemble_grid_table` | `_assemble_grid_table()` | L359 | 2 |
| `_render_markdown_table` | `_render_markdown_table()` | L374 | 2 |

## [`src/mcp.pl`](../src/mcp.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_mcp_cmd_help` | `_mcp_cmd_help()` | L3 | 2 |
| `_mcp_format_server_proto` | `_mcp_format_server_proto()` | L15 | 2 |
| `_mcp_format_named_count` | `_mcp_format_named_count()` | L25 | 2 |
| `_mcp_cmd_list` | `_mcp_cmd_list()` | L34 | 2 |
| `_mcp_cmd_add` | `_mcp_cmd_add()` | L63 | 2 |
| `_mcp_cmd_remove` | `_mcp_cmd_remove()` | L120 | 2 |
| `_mcp_cmd_refresh` | `_mcp_cmd_refresh()` | L143 | 2 |
| `_mcp_cmd_skills` | `_mcp_cmd_skills()` | L163 | 2 |
| `handle_mcp_command` | `handle_mcp_command()` | L185 | 2 |

## [`src/mcp_client.pl`](../src/mcp_client.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `mcp_unregister_server_tools` | `mcp_unregister_server_tools()` | L4 | 4 |
| `mcp_unregister_server_skills` | `mcp_unregister_server_skills()` | L33 | 4 |
| `mcp_disconnect_server` | `mcp_disconnect_server()` | L45 | 4 |
| `_mcp_fetch_paginated` | `_mcp_fetch_paginated()` | L59 | 4 |
| `_mcp_fetch_server_tools` | `_mcp_fetch_server_tools()` | L89 | 2 |
| `_mcp_cap_enabled` | `_mcp_cap_enabled()` | L94 | 2 |
| `_mcp_server_supports_skills` | `_mcp_server_supports_skills()` | L102 | 2 |
| `_mcp_fetch_server_skills` | `_mcp_fetch_server_skills()` | L122 | 2 |
| `_mcp_extract_error_msg` | `_mcp_extract_error_msg()` | L127 | 14 |
| `_mcp_apply_handshake_metadata` | `_mcp_apply_handshake_metadata()` | L136 | 4 |
| `_mcp_is_discover_unsupported` | `_mcp_is_discover_unsupported()` | L154 | 2 |
| `_mcp_handshake_1x` | `_mcp_handshake_1x()` | L172 | 2 |
| `_mcp_handshake` | `_mcp_handshake()` | L190 | 2 |
| `mcp_connect_server` | `mcp_connect_server()` | L213 | 6 |

## [`src/mcp_config.pl`](../src/mcp_config.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `get_mcp_config_path` | `get_mcp_config_path()` | L17 | 4 |
| `_normalize_mcp_headers` | `_normalize_mcp_headers()` | L38 | 2 |
| `parse_mcp_config` | `parse_mcp_config()` | L63 | 2 |
| `mcp_read_file` | `mcp_read_file()` | L111 | 2 |
| `load_mcp_config` | `load_mcp_config()` | L128 | 4 |
| `save_mcp_config` | `save_mcp_config()` | L181 | 4 |

## [`src/mcp_exec.pl`](../src/mcp_exec.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_mcp_format_content_item` | `_mcp_format_content_item()` | L4 | 2 |
| `mcp_format_call_result` | `mcp_format_call_result()` | L31 | 6 |
| `_mcp_poll_interval_sec` | `_mcp_poll_interval_sec()` | L65 | 2 |
| `_mcp_format_task_terminal` | `_mcp_format_task_terminal()` | L75 | 2 |
| `_mcp_coerce_elicit_value` | `_mcp_coerce_elicit_value()` | L98 | 2 |
| `_mcp_prompt_form_field` | `_mcp_prompt_form_field()` | L124 | 2 |
| `_mcp_elicit_form` | `_mcp_elicit_form()` | L155 | 2 |
| `_mcp_elicit_url` | `_mcp_elicit_url()` | L175 | 2 |
| `mcp_handle_elicitation` | `mcp_handle_elicitation()` | L190 | 2 |
| `_mcp_poll_task` | `_mcp_poll_task()` | L211 | 2 |
| `mcp_execute_tool` | `mcp_execute_tool()` | L254 | 2 |
| `_mcp_format_resource_result` | `_mcp_format_resource_result()` | L296 | 2 |
| `mcp_read_resource` | `mcp_read_resource()` | L320 | 2 |
| `mcp_init_all` | `mcp_init_all()` | L354 | 2 |

## [`src/mcp_protocol.pl`](../src/mcp_protocol.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_mcp_client_info` | `_mcp_client_info()` | L3 | 4 |
| `mcp_build_meta` | `mcp_build_meta()` | L11 | 4 |
| `_mcp_should_attach_meta` | `_mcp_should_attach_meta()` | L24 | 2 |
| `mcp_build_request` | `mcp_build_request()` | L37 | 18 |
| `mcp_build_notification` | `mcp_build_notification()` | L60 | 2 |
| `mcp_build_discover_request` | `mcp_build_discover_request()` | L73 | 2 |
| `mcp_build_init_request` | `mcp_build_init_request()` | L83 | 2 |
| `mcp_build_init_notification` | `mcp_build_init_notification()` | L99 | 2 |
| `mcp_build_tools_list_request` | `mcp_build_tools_list_request()` | L104 | 0 |
| `mcp_build_tools_call_request` | `mcp_build_tools_call_request()` | L111 | 2 |
| `mcp_build_tasks_get_request` | `mcp_build_tasks_get_request()` | L120 | 2 |
| `mcp_build_tasks_cancel_request` | `mcp_build_tasks_cancel_request()` | L127 | 2 |
| `mcp_build_tasks_update_request` | `mcp_build_tasks_update_request()` | L134 | 2 |
| `mcp_build_skills_list_request` | `mcp_build_skills_list_request()` | L143 | 0 |
| `mcp_build_resources_read_request` | `mcp_build_resources_read_request()` | L150 | 2 |
| `_mcp_extract_sse_data` | `_mcp_extract_sse_data()` | L157 | 4 |
| `mcp_parse_response` | `mcp_parse_response()` | L174 | 0 |
| `mcp_normalize_tool_schema` | `mcp_normalize_tool_schema()` | L213 | 2 |
| `mcp_normalize_tool` | `mcp_normalize_tool()` | L238 | 2 |

## [`src/mcp_transport.pl`](../src/mcp_transport.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_mcp_get_curl` | `_mcp_get_curl()` | L5 | 2 |
| `_mcp_get_cacert` | `_mcp_get_cacert()` | L14 | 2 |
| `_mcp_quote` | `_mcp_quote()` | L23 | 0 |
| `_mcp_protocol_version` | `_mcp_protocol_version()` | L30 | 2 |
| `_mcp_prepare_headers` | `_mcp_prepare_headers()` | L39 | 2 |
| `_mcp_write_curl_config` | `_mcp_write_curl_config()` | L66 | 2 |
| `_mcp_extract_session_id` | `_mcp_extract_session_id()` | L90 | 2 |
| `_mcp_format_result` | `_mcp_format_result()` | L109 | 2 |
| `mcp_http_post` | `mcp_http_post()` | L180 | 12 |

## [`src/models_menu.pl`](../src/models_menu.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_normalize_models` | `_normalize_models()` | L4 | 2 |
| `_select_model_nontty` | `_select_model_nontty()` | L21 | 2 |
| `_read_menu_key` | `_read_menu_key()` | L45 | 4 |
| `_render_menu_lines` | `_render_menu_lines()` | L103 | 2 |
| `select_model_interactive` | `select_model_interactive()` | L144 | 2 |

## [`src/prompts.pl`](../src/prompts.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `get_subagent_base_prompt` | `get_subagent_base_prompt()` | L117 | 0 |
| `_resolve_prompt_system_info` | `_resolve_prompt_system_info()` | L123 | 2 |
| `_resolve_prompt_os_cpu` | `_resolve_prompt_os_cpu()` | L135 | 4 |
| `_resolve_prompt_env_rules` | `_resolve_prompt_env_rules()` | L147 | 4 |
| `_compose_prompt_rules` | `_compose_prompt_rules()` | L155 | 4 |
| `_append_project_context` | `_append_project_context()` | L164 | 4 |
| `build_system_prompt` | `build_system_prompt()` | L177 | 2 |
| `build_subagent_prompt` | `build_subagent_prompt()` | L198 | 2 |
| `get_subagent_system_prompt` | `get_subagent_system_prompt()` | L235 | 2 |
| `get_subagent_initial_prompt` | `get_subagent_initial_prompt()` | L243 | 2 |
| `get_subagent_countdown_note` | `get_subagent_countdown_note()` | L249 | 4 |
| `get_subagent_graceful_exit_warning` | `get_subagent_graceful_exit_warning()` | L254 | 2 |

## [`src/prompts_context.pl`](../src/prompts_context.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `read_agents_file` | `read_agents_file()` | L5 | 2 |
| `_resolve_context_dirs` | `_resolve_context_dirs()` | L18 | 4 |
| `_is_same_inode` | `_is_same_inode()` | L27 | 4 |
| `get_agents_context` | `get_agents_context()` | L38 | 2 |
| `_clean_yaml_scalar` | `_clean_yaml_scalar()` | L64 | 2 |
| `_parse_frontmatter_block` | `_parse_frontmatter_block()` | L76 | 2 |
| `_first_body_summary_line` | `_first_body_summary_line()` | L101 | 2 |
| `parse_skill_frontmatter` | `parse_skill_frontmatter()` | L113 | 2 |
| `_scan_skills_dir` | `_scan_skills_dir()` | L143 | 2 |
| `discover_skills` | `discover_skills()` | L164 | 2 |
| `_sanitize_skill_field` | `_sanitize_skill_field()` | L177 | 2 |
| `get_skills_context` | `get_skills_context()` | L186 | 2 |
| `get_current_datetime_string` | `get_current_datetime_string()` | L223 | 2 |
| `get_effective_system_prompt` | `get_effective_system_prompt()` | L235 | 6 |

## [`src/providers.pl`](../src/providers.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `fetch_models` | `fetch_models()` | L2 | 2 |
| `_fetch_models_anthropic` | `_fetch_models_anthropic()` | L34 | 2 |
| `_fetch_models_gemini` | `_fetch_models_gemini()` | L66 | 2 |
| `_fetch_models_openai` | `_fetch_models_openai()` | L109 | 2 |
| `gemini_key_setup` | `gemini_key_setup()` | L157 | 2 |
| `_validate_gemini_key` | `_validate_gemini_key()` | L244 | 0 |
| `_maybe_save_gemini_key` | `_maybe_save_gemini_key()` | L280 | 0 |

## [`src/providers_request.pl`](../src/providers_request.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `build_headers` | `build_headers()` | L7 | 6 |
| `build_request` | `build_request()` | L21 | 6 |
| `_merge_consecutive_anthropic_messages` | `_merge_consecutive_anthropic_messages()` | L30 | 2 |
| `build_request_anthropic` | `build_request_anthropic()` | L57 | 2 |
| `build_request_gemini` | `build_request_gemini()` | L90 | 2 |
| `_clean_gemini_schema` | `_clean_gemini_schema()` | L141 | 0 |
| `_gemini_thinking_config` | `_gemini_thinking_config()` | L253 | 2 |
| `_schema_fix_booleans` | `_schema_fix_booleans()` | L269 | 2 |
| `build_request_openai` | `build_request_openai()` | L291 | 2 |

## [`src/providers_response.pl`](../src/providers_response.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_merge_consecutive_blocks` | `_merge_consecutive_blocks()` | L1 | 2 |
| `parse_response` | `parse_response()` | L22 | 6 |
| `_decode_openai_tool_args` | `_decode_openai_tool_args()` | L37 | 2 |
| `parse_response_openai` | `parse_response_openai()` | L53 | 2 |
| `parse_response_anthropic` | `parse_response_anthropic()` | L84 | 2 |
| `parse_response_gemini` | `parse_response_gemini()` | L94 | 2 |
| `has_thinking_block` | `has_thinking_block()` | L149 | 4 |
| `is_response_truncated` | `is_response_truncated()` | L158 | 2 |
| `extract_api_usage_anthropic` | `extract_api_usage_anthropic()` | L183 | 2 |
| `extract_api_usage_gemini` | `extract_api_usage_gemini()` | L195 | 2 |
| `extract_api_usage_openai` | `extract_api_usage_openai()` | L213 | 2 |
| `extract_api_usage` | `extract_api_usage()` | L230 | 2 |

## [`src/session.pl`](../src/session.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `get_current_model` | `get_current_model()` | L2 | 2 |
| `get_current_provider` | `get_current_provider()` | L6 | 2 |
| `get_current_api_url` | `get_current_api_url()` | L10 | 2 |
| `get_auto_mode` | `get_auto_mode()` | L14 | 2 |
| `set_auto_mode` | `set_auto_mode()` | L18 | 4 |
| `get_max_tokens` | `get_max_tokens()` | L24 | 2 |
| `set_max_tokens` | `set_max_tokens()` | L28 | 2 |
| `_default_session_stats` | `_default_session_stats()` | L39 | 6 |
| `get_session_stats` | `get_session_stats()` | L54 | 14 |
| `record_session_api_usage` | `record_session_api_usage()` | L64 | 4 |
| `record_session_tool_call` | `record_session_tool_call()` | L83 | 4 |
| `record_session_subagent_call` | `record_session_subagent_call()` | L96 | 2 |
| `generate_session_id` | `generate_session_id()` | L106 | 4 |
| `init_session` | `init_session()` | L125 | 6 |
| `get_current_session` | `get_current_session()` | L146 | 4 |
| `archive_session` | `archive_session()` | L151 | 2 |
| `handle_new_command` | `handle_new_command()` | L159 | 2 |
| `show_help` | `show_help()` | L173 | 2 |
| `handle_ctx_command` | `handle_ctx_command()` | L195 | 2 |
| `handle_auto_command` | `handle_auto_command()` | L220 | 2 |
| `handle_manual_command` | `handle_manual_command()` | L228 | 2 |
| `handle_models_command` | `handle_models_command()` | L236 | 2 |
| `handle_stats_command` | `handle_stats_command()` | L263 | 2 |
| `handle_sysinfo_command` | `handle_sysinfo_command()` | L278 | 2 |

## [`src/session_compact.pl`](../src/session_compact.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `compact_tool_result_content` | `compact_tool_result_content()` | L2 | 2 |
| `estimate_session_chars` | `estimate_session_chars()` | L58 | 4 |
| `_find_user_turn_indices` | `_find_user_turn_indices()` | L84 | 4 |
| `count_user_turns` | `count_user_turns()` | L110 | 6 |
| `count_assistant_turns` | `count_assistant_turns()` | L118 | 2 |
| `compact_session_history` | `compact_session_history()` | L131 | 4 |
| `auto_compact_session_if_needed` | `auto_compact_session_if_needed()` | L193 | 2 |
| `handle_compact_command` | `handle_compact_command()` | L218 | 2 |

## [`src/session_store.pl`](../src/session_store.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `get_sessions_dir` | `get_sessions_dir()` | L13 | 18 |
| `get_max_saved_sessions` | `get_max_saved_sessions()` | L21 | 2 |
| `is_valid_session_id` | `is_valid_session_id()` | L29 | 10 |
| `atomic_write_file` | `atomic_write_file()` | L39 | 4 |
| `_read_file_utf8` | `_read_file_utf8()` | L73 | 6 |
| `_count_user_turns_from_messages` | `_count_user_turns_from_messages()` | L82 | 2 |
| `_extract_session_index_entry` | `_extract_session_index_entry()` | L105 | 4 |
| `save_sessions_index` | `save_sessions_index()` | L124 | 6 |
| `rebuild_sessions_index` | `rebuild_sessions_index()` | L133 | 2 |
| `load_sessions_index` | `load_sessions_index()` | L169 | 10 |
| `_prune_old_sessions` | `_prune_old_sessions()` | L188 | 2 |
| `save_session` | `save_session()` | L205 | 10 |
| `load_session` | `load_session()` | L271 | 6 |
| `delete_session` | `delete_session()` | L287 | 2 |
| `list_sessions` | `list_sessions()` | L304 | 0 |
| `_resolve_result` | `_resolve_result()` | L330 | 2 |
| `resolve_session_id` | `resolve_session_id()` | L342 | 6 |

## [`src/session_title.pl`](../src/session_title.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_sanitize_session_title` | `_sanitize_session_title()` | L6 | 6 |
| `sanitize_session_title` | `sanitize_session_title()` | L20 | 0 |
| `_generate_fallback_title` | `_generate_fallback_title()` | L24 | 2 |
| `_extract_first_user_prompt` | `_extract_first_user_prompt()` | L35 | 2 |
| `_has_assistant_message` | `_has_assistant_message()` | L54 | 2 |
| `generate_and_set_session_title` | `generate_and_set_session_title()` | L63 | 4 |
| `generate_session_title` | `generate_session_title()` | L135 | 0 |
| `switch_to_session` | `switch_to_session()` | L139 | 4 |
| `delete_session_command` | `delete_session_command()` | L184 | 2 |
| `handle_session_command` | `handle_session_command()` | L216 | 2 |

## [`src/sessions_menu.pl`](../src/sessions_menu.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_normalize_path` | `_normalize_path()` | L3 | 2 |
| `get_recent_sessions` | `get_recent_sessions()` | L10 | 2 |
| `_format_session_menu_row` | `_format_session_menu_row()` | L44 | 4 |
| `select_session_nontty` | `select_session_nontty()` | L77 | 2 |
| `_render_session_menu_lines` | `_render_session_menu_lines()` | L125 | 2 |
| `select_session_interactive` | `select_session_interactive()` | L194 | 2 |
| `handle_sessions_command` | `handle_sessions_command()` | L332 | 2 |

## [`src/subagents.pl`](../src/subagents.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_normalize_subagent_type` | `_normalize_subagent_type()` | L3 | 2 |
| `_resolve_subagent_model` | `_resolve_subagent_model()` | L8 | 2 |
| `_extract_subagent_turn_blocks` | `_extract_subagent_turn_blocks()` | L21 | 2 |
| `_build_subagent_continuation_prompt` | `_build_subagent_continuation_prompt()` | L36 | 2 |
| `_execute_subagent_tool_call` | `_execute_subagent_tool_call()` | L43 | 2 |
| `_run_subagent_tool_calls` | `_run_subagent_tool_calls()` | L55 | 2 |
| `_handle_subagent_error` | `_handle_subagent_error()` | L79 | 2 |
| `_fetch_subagent_turn` | `_fetch_subagent_turn()` | L87 | 2 |
| `_finalize_subagent_text` | `_finalize_subagent_text()` | L107 | 2 |
| `_format_subagent_max_turns_summary` | `_format_subagent_max_turns_summary()` | L113 | 2 |
| `_can_continue_subagent` | `_can_continue_subagent()` | L119 | 2 |
| `_inject_subagent_turn_warning` | `_inject_subagent_turn_warning()` | L127 | 2 |
| `run_subagent` | `run_subagent()` | L135 | 2 |

## [`src/system_info.pl`](../src/system_info.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `get_system_info_file` | `get_system_info_file()` | L13 | 5 |
| `load_system_info` | `load_system_info()` | L25 | 2 |
| `save_system_info` | `save_system_info()` | L48 | 1 |
| `_wrap_cell_text` | `_wrap_cell_text()` | L101 | 2 |
| `format_system_info_table` | `format_system_info_table()` | L128 | 3 |
| `get_default_system_info` | `get_default_system_info()` | L179 | 6 |
| `get_system_info` | `get_system_info()` | L191 | 4 |
| `_format_env_shell` | `_format_env_shell()` | L215 | 2 |
| `_format_env_https` | `_format_env_https()` | L242 | 2 |
| `_format_env_toolchain` | `_format_env_toolchain()` | L264 | 2 |
| `format_system_environment_rules` | `format_system_environment_rules()` | L278 | 2 |

## [`src/system_info_detect.pl`](../src/system_info_detect.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_format_ram` | `_format_ram()` | L12 | 2 |
| `_parse_bash_version` | `_parse_bash_version()` | L25 | 2 |
| `_format_cpu_info` | `_format_cpu_info()` | L39 | 2 |
| `_format_python_versions` | `_format_python_versions()` | L55 | 2 |
| `_detect_os` | `_detect_os()` | L80 | 2 |
| `_detect_host` | `_detect_host()` | L154 | 2 |
| `_detect_cpu_family` | `_detect_cpu_family()` | L162 | 2 |
| `_detect_cpu` | `_detect_cpu()` | L177 | 2 |
| `_detect_ram` | `_detect_ram()` | L221 | 2 |
| `_detect_bash` | `_detect_bash()` | L249 | 2 |
| `_detect_perl` | `_detect_perl()` | L254 | 2 |
| `_detect_python` | `_detect_python()` | L260 | 2 |
| `detect_system_info` | `detect_system_info()` | L316 | 3 |
| `clear_system_info_cache` | `clear_system_info_cache()` | L328 | 0 |

## [`src/terminal.pl`](../src/terminal.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `read_line_interactive` | `read_line_interactive()` | L11 | 10 |
| `read_secret_or_cancel` | `read_secret_or_cancel()` | L363 | 4 |
| `read_line_or_cancel` | `read_line_or_cancel()` | L370 | 2 |
| `_read_prompt_or_cancel` | `_read_prompt_or_cancel()` | L375 | 4 |

## [`src/terminal_geometry.pl`](../src/terminal_geometry.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_has_hires_time` | `_has_hires_time()` | L8 | 2 |
| `_hires_time` | `_hires_time()` | L9 | 4 |
| `_debug_log` | `_debug_log()` | L17 | 6 |
| `_utf8_char_len` | `_utf8_char_len()` | L40 | 2 |
| `_char_width` | `_char_width()` | L51 | 6 |
| `_display_width_chars` | `_display_width_chars()` | L64 | 6 |
| `_display_width` | `_display_width()` | L72 | 0 |
| `_term_size` | `_term_size()` | L90 | 6 |
| `_is_cached_term_valid` | `_is_cached_term_valid()` | L112 | 2 |
| `_read_cpr_number` | `_read_cpr_number()` | L116 | 2 |
| `_query_cursor_pos` | `_query_cursor_pos()` | L140 | 4 |
| `_query_cursor_row` | `_query_cursor_row()` | L180 | 4 |
| `_probe_terminal_size` | `_probe_terminal_size()` | L196 | 2 |
| `_is_legacy_darwin` | `_is_legacy_darwin()` | L228 | 2 |
| `_should_probe_terminal_size` | `_should_probe_terminal_size()` | L240 | 2 |
| `_resolve_terminal_geometry` | `_resolve_terminal_geometry()` | L249 | 2 |
| `_walk_position` | `_walk_position()` | L279 | 2 |

## [`src/tool_params.pl`](../src/tool_params.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_first_nonempty_param` | `_first_nonempty_param()` | L2 | 16 |
| `resolve_path_param` | `resolve_path_param()` | L11 | 12 |
| `resolve_content_param` | `resolve_content_param()` | L16 | 8 |
| `resolve_command_param` | `resolve_command_param()` | L25 | 4 |
| `_first_positive_int_param` | `_first_positive_int_param()` | L30 | 8 |
| `resolve_timeout_param` | `resolve_timeout_param()` | L45 | 4 |
| `resolve_max_output_param` | `resolve_max_output_param()` | L50 | 4 |
| `_relative_search_path` | `_relative_search_path()` | L55 | 4 |
| `_glob_to_regex` | `_glob_to_regex()` | L69 | 4 |
| `_compile_search_regex` | `_compile_search_regex()` | L123 | 2 |

## [`src/tools.pl`](../src/tools.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `confirm` | `confirm()` | L142 | 8 |
| `confirm_tool` | `confirm_tool()` | L149 | 14 |
| `get_subagent_tools` | `get_subagent_tools()` | L158 | 2 |
| `format_tool_result` | `format_tool_result()` | L187 | 6 |
| `_tool_invoke_subagent` | `_tool_invoke_subagent()` | L200 | 0 |
| `_tool_mcp_read_resource` | `_tool_mcp_read_resource()` | L208 | 0 |
| `run_tool` | `run_tool()` | L226 | 4 |
| `_dispatch_tool` | `_dispatch_tool()` | L242 | 2 |

## [`src/tools_exec.pl`](../src/tools_exec.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_shell_hires_time` | `_shell_hires_time()` | L3 | 4 |
| `_kill_process_tree` | `_kill_process_tree()` | L7 | 4 |
| `_truncate_output` | `_truncate_output()` | L19 | 4 |
| `_slurp_temp_output` | `_slurp_temp_output()` | L35 | 2 |
| `_execute_shell_fallback` | `_execute_shell_fallback()` | L53 | 2 |
| `_execute_shell_command` | `_execute_shell_command()` | L77 | 2 |
| `_tool_run_shell` | `_tool_run_shell()` | L126 | 0 |
| `_tool_fetch_url` | `_tool_fetch_url()` | L146 | 0 |

## [`src/tools_file.pl`](../src/tools_file.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_ensure_parent_dir` | `_ensure_parent_dir()` | L2 | 2 |
| `_slice_file_lines` | `_slice_file_lines()` | L14 | 2 |
| `_tool_read_file` | `_tool_read_file()` | L25 | 0 |
| `_tool_write_file` | `_tool_write_file()` | L40 | 0 |
| `_count_substring_occurrences` | `_count_substring_occurrences()` | L57 | 2 |
| `_edit_file_by_target` | `_edit_file_by_target()` | L68 | 2 |
| `_expected_line_slice` | `_expected_line_slice()` | L92 | 2 |
| `_compute_relocated_range` | `_compute_relocated_range()` | L100 | 2 |
| `_relocate_target_lines` | `_relocate_target_lines()` | L110 | 2 |
| `_validate_edit_line_bounds` | `_validate_edit_line_bounds()` | L133 | 2 |
| `_apply_line_edit` | `_apply_line_edit()` | L142 | 2 |
| `_edit_file_by_range` | `_edit_file_by_range()` | L159 | 2 |
| `_tool_edit_file` | `_tool_edit_file()` | L179 | 0 |
| `_tool_list_dir` | `_tool_list_dir()` | L199 | 0 |
| `_grep_scan_file` | `_grep_scan_file()` | L217 | 2 |
| `_tool_grep` | `_tool_grep()` | L243 | 0 |
| `_tool_glob` | `_tool_glob()` | L323 | 0 |

## [`src/transport.pl`](../src/transport.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_is_tty_active` | `_is_tty_active()` | L3 | 8 |
| `_has_request_body` | `_has_request_body()` | L8 | 4 |
| `_read_and_unlink` | `_read_and_unlink()` | L14 | 6 |
| `_create_secure_tempfile` | `_create_secure_tempfile()` | L30 | 8 |
| `_write_curl_config` | `_write_curl_config()` | L48 | 2 |
| `_build_curl_cmd` | `_build_curl_cmd()` | L77 | 4 |
| `_run_curl_sync` | `_run_curl_sync()` | L82 | 2 |
| `_exec_curl_child` | `_exec_curl_child()` | L89 | 2 |
| `_wait_curl_timer` | `_wait_curl_timer()` | L101 | 2 |
| `_execute_curl` | `_execute_curl()` | L118 | 2 |
| `_decode_api_response` | `_decode_api_response()` | L150 | 2 |
| `_is_retryable_error` | `_is_retryable_error()` | L171 | 2 |
| `_call_api_once` | `_call_api_once()` | L181 | 2 |
| `call_api` | `call_api()` | L229 | 12 |
| `quote` | `quote()` | L256 | 4 |

## [`src/ui.pl`](../src/ui.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `extract_basename` | `extract_basename()` | L3 | 6 |
| `truncate_text` | `truncate_text()` | L14 | 14 |
| `_format_line_range` | `_format_line_range()` | L29 | 4 |
| `_summary_file_base` | `_summary_file_base()` | L44 | 6 |
| `_summary_read_file` | `_summary_read_file()` | L50 | 0 |
| `_summary_write_file` | `_summary_write_file()` | L56 | 0 |
| `_summary_edit_file` | `_summary_edit_file()` | L64 | 0 |
| `_summary_run_shell` | `_summary_run_shell()` | L74 | 0 |
| `_summary_list_dir` | `_summary_list_dir()` | L80 | 0 |
| `_summary_pattern_and_path` | `_summary_pattern_and_path()` | L86 | 4 |
| `_summary_grep` | `_summary_grep()` | L96 | 0 |
| `_summary_glob` | `_summary_glob()` | L97 | 0 |
| `_format_subagent_tag` | `_format_subagent_tag()` | L99 | 4 |
| `_summary_invoke_subagent` | `_summary_invoke_subagent()` | L104 | 0 |
| `_summary_fetch_url` | `_summary_fetch_url()` | L114 | 0 |
| `_summary_generic_tool` | `_summary_generic_tool()` | L120 | 0 |
| `format_tool_summary` | `format_tool_summary()` | L144 | 4 |
| `format_tool_call` | `format_tool_call()` | L154 | 2 |
| `tool_call_gap` | `tool_call_gap()` | L164 | 2 |
| `format_thinking_status` | `format_thinking_status()` | L169 | 4 |
| `finalize_thinking_line` | `finalize_thinking_line()` | L179 | 2 |
| `clear_thinking_line` | `clear_thinking_line()` | L184 | 6 |
| `_can_show_startup_status` | `_can_show_startup_status()` | L191 | 6 |
| `_format_startup_status_line` | `_format_startup_status_line()` | L199 | 4 |
| `startup_status_step` | `startup_status_step()` | L206 | 4 |
| `startup_status_update_last` | `startup_status_update_last()` | L215 | 2 |
| `startup_status_clear` | `startup_status_clear()` | L224 | 2 |
| `format_retry_status` | `format_retry_status()` | L236 | 2 |
| `format_subagent_start` | `format_subagent_start()` | L245 | 2 |
| `format_subagent_tool_call` | `format_subagent_tool_call()` | L255 | 2 |
| `format_subagent_finish` | `format_subagent_finish()` | L264 | 4 |
| `slow_print` | `slow_print()` | L274 | 2 |
| `show_banner` | `show_banner()` | L292 | 2 |

## [`src/ui_session.pl`](../src/ui_session.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `format_duration` | `format_duration()` | L3 | 2 |
| `format_number_comma` | `format_number_comma()` | L25 | 8 |
| `_format_stats_header` | `_format_stats_header()` | L38 | 2 |
| `_format_stats_activity` | `_format_stats_activity()` | L65 | 2 |
| `_format_stats_tokens` | `_format_stats_tokens()` | L85 | 2 |
| `_format_stats_tools` | `_format_stats_tools()` | L110 | 2 |
| `_format_stats_compaction` | `_format_stats_compaction()` | L132 | 2 |
| `format_session_stats` | `format_session_stats()` | L147 | 2 |
| `_extract_message_text_preview` | `_extract_message_text_preview()` | L165 | 2 |
| `_find_recent_session_exchanges` | `_find_recent_session_exchanges()` | L192 | 2 |
| `format_session_resume_summary` | `format_session_resume_summary()` | L235 | 4 |
