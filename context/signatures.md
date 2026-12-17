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
| `cursor_show` | `cursor_show()` | L265 | 16 |
| `configure_provider` | `configure_provider()` | L332 | 6 |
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
| `_tool_boundaries_rules` | `_tool_boundaries_rules()` | L1232 | 0 |
| `_main_intro` | `_main_intro()` | L1275 | 4 |
| `_plan_intro` | `_plan_intro()` | L1291 | 4 |
| `_build_intro` | `_build_intro()` | L1307 | 4 |
| `_compose_prompt_rules` | `_compose_prompt_rules()` | L1322 | 4 |
| `get_subagent_base_prompt` | `get_subagent_base_prompt()` | L1340 | 0 |
| `_resolve_prompt_system_info` | `_resolve_prompt_system_info()` | L1346 | 2 |
| `_resolve_prompt_os_cpu` | `_resolve_prompt_os_cpu()` | L1358 | 4 |
| `_resolve_prompt_env_rules` | `_resolve_prompt_env_rules()` | L1370 | 4 |
| `_append_project_context` | `_append_project_context()` | L1378 | 4 |
| `build_system_prompt` | `build_system_prompt()` | L1391 | 2 |
| `build_subagent_prompt` | `build_subagent_prompt()` | L1399 | 2 |
| `get_subagent_system_prompt` | `get_subagent_system_prompt()` | L1411 | 2 |
| `get_subagent_initial_prompt` | `get_subagent_initial_prompt()` | L1419 | 2 |
| `get_subagent_countdown_note` | `get_subagent_countdown_note()` | L1425 | 4 |
| `get_subagent_graceful_exit_warning` | `get_subagent_graceful_exit_warning()` | L1430 | 2 |
| `read_agents_file` | `read_agents_file()` | L1449 | 2 |
| `_resolve_context_dirs` | `_resolve_context_dirs()` | L1462 | 4 |
| `_is_same_inode` | `_is_same_inode()` | L1471 | 4 |
| `get_agents_context` | `get_agents_context()` | L1482 | 2 |
| `_clean_yaml_scalar` | `_clean_yaml_scalar()` | L1508 | 2 |
| `_parse_frontmatter_block` | `_parse_frontmatter_block()` | L1520 | 2 |
| `_first_body_summary_line` | `_first_body_summary_line()` | L1545 | 2 |
| `parse_skill_frontmatter` | `parse_skill_frontmatter()` | L1557 | 2 |
| `_scan_skills_dir` | `_scan_skills_dir()` | L1587 | 2 |
| `discover_skills` | `discover_skills()` | L1608 | 2 |
| `_sanitize_skill_field` | `_sanitize_skill_field()` | L1621 | 2 |
| `get_skills_context` | `get_skills_context()` | L1630 | 2 |
| `get_current_datetime_string` | `get_current_datetime_string()` | L1667 | 0 |
| `get_current_date_string` | `get_current_date_string()` | L1679 | 2 |
| `get_effective_system_prompt` | `get_effective_system_prompt()` | L1690 | 6 |
| `_interrupt_now` | `_interrupt_now()` | L1737 | 4 |
| `begin_interrupt_watch` | `begin_interrupt_watch()` | L1741 | 2 |
| `end_interrupt_watch` | `end_interrupt_watch()` | L1764 | 4 |
| `is_interrupt_watch_active` | `is_interrupt_watch_active()` | L1776 | 2 |
| `is_interrupted` | `is_interrupted()` | L1780 | 0 |
| `trigger_interrupt` | `trigger_interrupt()` | L1784 | 2 |
| `_read_watch_byte` | `_read_watch_byte()` | L1789 | 6 |
| `_consume_escape_sequence` | `_consume_escape_sequence()` | L1803 | 2 |
| `_handle_esc_byte` | `_handle_esc_byte()` | L1820 | 2 |
| `check_interrupt` | `check_interrupt()` | L1836 | 10 |
| `die_if_interrupted` | `die_if_interrupted()` | L1858 | 20 |
| `is_interrupt_error` | `is_interrupt_error()` | L1863 | 10 |
| `interruptible_sleep` | `interruptible_sleep()` | L1869 | 6 |
| `encode` | `encode()` | L1900 | 49 |
| `encode_string` | `encode_string()` | L1929 | 2 |
| `decode` | `decode()` | L1941 | 53 |
| `_skip_ws` | `_skip_ws()` | L1949 | 6 |
| `_decode_value` | `_decode_value()` | L1955 | 6 |
| `_decode_object` | `_decode_object()` | L1991 | 2 |
| `_decode_array` | `_decode_array()` | L2016 | 2 |
| `_decode_string` | `_decode_string()` | L2037 | 4 |
| `_is_tty_active` | `_is_tty_active()` | L2117 | 8 |
| `_has_request_body` | `_has_request_body()` | L2122 | 4 |
| `_read_and_unlink` | `_read_and_unlink()` | L2128 | 6 |
| `_create_secure_tempfile` | `_create_secure_tempfile()` | L2144 | 8 |
| `_write_curl_config` | `_write_curl_config()` | L2162 | 2 |
| `_build_curl_cmd` | `_build_curl_cmd()` | L2191 | 4 |
| `_run_curl_sync` | `_run_curl_sync()` | L2196 | 2 |
| `_exec_curl_child` | `_exec_curl_child()` | L2203 | 2 |
| `_wait_curl_timer` | `_wait_curl_timer()` | L2215 | 2 |
| `_execute_curl` | `_execute_curl()` | L2237 | 2 |
| `_decode_api_response` | `_decode_api_response()` | L2269 | 2 |
| `_is_retryable_error` | `_is_retryable_error()` | L2290 | 2 |
| `_call_api_once` | `_call_api_once()` | L2301 | 2 |
| `call_api` | `call_api()` | L2349 | 12 |
| `quote` | `quote()` | L2382 | 4 |
| `build_headers` | `build_headers()` | L2396 | 6 |
| `build_request` | `build_request()` | L2410 | 6 |
| `_merge_consecutive_anthropic_messages` | `_merge_consecutive_anthropic_messages()` | L2419 | 2 |
| `build_request_anthropic` | `build_request_anthropic()` | L2446 | 2 |
| `build_request_gemini` | `build_request_gemini()` | L2479 | 2 |
| `_clean_gemini_schema` | `_clean_gemini_schema()` | L2530 | 0 |
| `_gemini_thinking_config` | `_gemini_thinking_config()` | L2642 | 2 |
| `_schema_fix_booleans` | `_schema_fix_booleans()` | L2658 | 2 |
| `build_request_openai` | `build_request_openai()` | L2680 | 2 |
| `_merge_consecutive_blocks` | `_merge_consecutive_blocks()` | L2749 | 2 |
| `parse_response` | `parse_response()` | L2770 | 6 |
| `_decode_openai_tool_args` | `_decode_openai_tool_args()` | L2785 | 2 |
| `parse_response_openai` | `parse_response_openai()` | L2801 | 2 |
| `parse_response_anthropic` | `parse_response_anthropic()` | L2832 | 2 |
| `parse_response_gemini` | `parse_response_gemini()` | L2842 | 2 |
| `has_thinking_block` | `has_thinking_block()` | L2897 | 4 |
| `is_response_truncated` | `is_response_truncated()` | L2906 | 2 |
| `extract_api_usage_anthropic` | `extract_api_usage_anthropic()` | L2931 | 2 |
| `extract_api_usage_gemini` | `extract_api_usage_gemini()` | L2943 | 2 |
| `extract_api_usage_openai` | `extract_api_usage_openai()` | L2961 | 2 |
| `extract_api_usage` | `extract_api_usage()` | L2978 | 2 |
| `fetch_models` | `fetch_models()` | L3001 | 2 |
| `_fetch_models_anthropic` | `_fetch_models_anthropic()` | L3033 | 2 |
| `_fetch_models_gemini` | `_fetch_models_gemini()` | L3065 | 2 |
| `_fetch_models_openai` | `_fetch_models_openai()` | L3108 | 2 |
| `gemini_key_setup` | `gemini_key_setup()` | L3156 | 2 |
| `_validate_gemini_key` | `_validate_gemini_key()` | L3243 | 0 |
| `_maybe_save_gemini_key` | `_maybe_save_gemini_key()` | L3279 | 0 |
| `_normalize_models` | `_normalize_models()` | L3322 | 2 |
| `_select_model_nontty` | `_select_model_nontty()` | L3339 | 2 |
| `_read_menu_key` | `_read_menu_key()` | L3363 | 4 |
| `_render_menu_lines` | `_render_menu_lines()` | L3421 | 2 |
| `select_model_interactive` | `select_model_interactive()` | L3462 | 2 |
| `get_sessions_dir` | `get_sessions_dir()` | L3599 | 18 |
| `get_max_saved_sessions` | `get_max_saved_sessions()` | L3607 | 2 |
| `is_valid_session_id` | `is_valid_session_id()` | L3615 | 10 |
| `atomic_write_file` | `atomic_write_file()` | L3625 | 4 |
| `_read_file_utf8` | `_read_file_utf8()` | L3659 | 6 |
| `_count_user_turns_from_messages` | `_count_user_turns_from_messages()` | L3668 | 2 |
| `_extract_session_index_entry` | `_extract_session_index_entry()` | L3691 | 4 |
| `save_sessions_index` | `save_sessions_index()` | L3710 | 6 |
| `rebuild_sessions_index` | `rebuild_sessions_index()` | L3719 | 2 |
| `load_sessions_index` | `load_sessions_index()` | L3755 | 10 |
| `_prune_old_sessions` | `_prune_old_sessions()` | L3774 | 2 |
| `save_session` | `save_session()` | L3791 | 10 |
| `load_session` | `load_session()` | L3857 | 6 |
| `delete_session` | `delete_session()` | L3873 | 2 |
| `list_sessions` | `list_sessions()` | L3890 | 2 |
| `_resolve_result` | `_resolve_result()` | L3916 | 2 |
| `resolve_session_id` | `resolve_session_id()` | L3928 | 6 |
| `get_current_model` | `get_current_model()` | L3996 | 2 |
| `get_current_provider` | `get_current_provider()` | L4000 | 2 |
| `get_current_api_url` | `get_current_api_url()` | L4004 | 2 |
| `get_auto_mode` | `get_auto_mode()` | L4008 | 2 |
| `set_auto_mode` | `set_auto_mode()` | L4012 | 4 |
| `get_max_tokens` | `get_max_tokens()` | L4018 | 2 |
| `set_max_tokens` | `set_max_tokens()` | L4022 | 2 |
| `_default_session_stats` | `_default_session_stats()` | L4033 | 6 |
| `get_session_stats` | `get_session_stats()` | L4048 | 14 |
| `record_session_api_usage` | `record_session_api_usage()` | L4058 | 4 |
| `record_session_tool_call` | `record_session_tool_call()` | L4077 | 4 |
| `record_session_subagent_call` | `record_session_subagent_call()` | L4090 | 2 |
| `generate_session_id` | `generate_session_id()` | L4100 | 4 |
| `init_session` | `init_session()` | L4119 | 6 |
| `get_current_session` | `get_current_session()` | L4140 | 6 |
| `archive_session` | `archive_session()` | L4145 | 2 |
| `handle_new_command` | `handle_new_command()` | L4153 | 2 |
| `show_help` | `show_help()` | L4167 | 2 |
| `handle_ctx_command` | `handle_ctx_command()` | L4189 | 2 |
| `handle_auto_command` | `handle_auto_command()` | L4214 | 2 |
| `handle_manual_command` | `handle_manual_command()` | L4222 | 2 |
| `handle_models_command` | `handle_models_command()` | L4230 | 2 |
| `handle_stats_command` | `handle_stats_command()` | L4257 | 2 |
| `handle_sysinfo_command` | `handle_sysinfo_command()` | L4272 | 2 |
| `compact_tool_result_content` | `compact_tool_result_content()` | L4287 | 2 |
| `estimate_session_chars` | `estimate_session_chars()` | L4343 | 4 |
| `_find_user_turn_indices` | `_find_user_turn_indices()` | L4369 | 4 |
| `count_user_turns` | `count_user_turns()` | L4395 | 6 |
| `count_assistant_turns` | `count_assistant_turns()` | L4403 | 2 |
| `compact_session_history` | `compact_session_history()` | L4416 | 4 |
| `auto_compact_session_if_needed` | `auto_compact_session_if_needed()` | L4478 | 2 |
| `handle_compact_command` | `handle_compact_command()` | L4503 | 2 |
| `_sanitize_session_title` | `_sanitize_session_title()` | L4530 | 6 |
| `sanitize_session_title` | `sanitize_session_title()` | L4544 | 0 |
| `_generate_fallback_title` | `_generate_fallback_title()` | L4548 | 2 |
| `_extract_first_user_prompt` | `_extract_first_user_prompt()` | L4559 | 2 |
| `_has_assistant_message` | `_has_assistant_message()` | L4578 | 2 |
| `generate_and_set_session_title` | `generate_and_set_session_title()` | L4587 | 4 |
| `generate_session_title` | `generate_session_title()` | L4659 | 0 |
| `switch_to_session` | `switch_to_session()` | L4663 | 4 |
| `delete_session_command` | `delete_session_command()` | L4708 | 2 |
| `handle_session_command` | `handle_session_command()` | L4740 | 2 |
| `_normalize_path` | `_normalize_path()` | L4773 | 2 |
| `get_recent_sessions` | `get_recent_sessions()` | L4780 | 2 |
| `_format_session_menu_row` | `_format_session_menu_row()` | L4814 | 4 |
| `select_session_nontty` | `select_session_nontty()` | L4847 | 2 |
| `_render_session_menu_lines` | `_render_session_menu_lines()` | L4895 | 2 |
| `select_session_interactive` | `select_session_interactive()` | L4964 | 2 |
| `handle_sessions_command` | `handle_sessions_command()` | L5102 | 2 |
| `get_hooks_dir` | `get_hooks_dir()` | L5175 | 2 |
| `hook_script_path` | `hook_script_path()` | L5182 | 2 |
| `hook_warn` | `hook_warn()` | L5188 | 2 |
| `_hook_timeout` | `_hook_timeout()` | L5193 | 2 |
| `_hook_disabled` | `_hook_disabled()` | L5198 | 2 |
| `_hook_stat_problem` | `_hook_stat_problem()` | L5205 | 2 |
| `_hook_unsafe_reason` | `_hook_unsafe_reason()` | L5212 | 2 |
| `hook_path_is_safe` | `hook_path_is_safe()` | L5226 | 2 |
| `_hook_build_payload` | `_hook_build_payload()` | L5233 | 2 |
| `_hook_env` | `_hook_env()` | L5252 | 2 |
| `_hook_write_file` | `_hook_write_file()` | L5266 | 2 |
| `_hook_slurp` | `_hook_slurp()` | L5274 | 2 |
| `_hook_exec_child` | `_hook_exec_child()` | L5290 | 2 |
| `_hook_wait` | `_hook_wait()` | L5301 | 2 |
| `_hook_collect` | `_hook_collect()` | L5314 | 2 |
| `_hook_spawn_and_wait` | `_hook_spawn_and_wait()` | L5325 | 2 |
| `_hook_run_process` | `_hook_run_process()` | L5339 | 2 |
| `_hook_new_result` | `_hook_new_result()` | L5349 | 6 |
| `_hook_add_warning` | `_hook_add_warning()` | L5358 | 8 |
| `_hook_error_result` | `_hook_error_result()` | L5363 | 4 |
| `_hook_clean_context` | `_hook_clean_context()` | L5372 | 2 |
| `_hook_trim` | `_hook_trim()` | L5381 | 4 |
| `_hook_apply_block` | `_hook_apply_block()` | L5390 | 2 |
| `_hook_apply_fields` | `_hook_apply_fields()` | L5414 | 2 |
| `_hook_parse_stdout` | `_hook_parse_stdout()` | L5426 | 2 |
| `_hook_parse_result` | `_hook_parse_result()` | L5434 | 2 |
| `_hook_skipped` | `_hook_skipped()` | L5456 | 2 |
| `_hook_execute` | `_hook_execute()` | L5464 | 2 |
| `run_hook` | `run_hook()` | L5474 | 10 |
| `hook_pre_tool_use` | `hook_pre_tool_use()` | L5488 | 2 |
| `hook_post_tool_use` | `hook_post_tool_use()` | L5498 | 2 |
| `hook_user_prompt_submit` | `hook_user_prompt_submit()` | L5510 | 2 |
| `_hook_in_subagent` | `_hook_in_subagent()` | L5520 | 4 |
| `hook_session_start` | `hook_session_start()` | L5524 | 8 |
| `hook_session_end` | `hook_session_end()` | L5534 | 8 |
| `_ensure_parent_dir` | `_ensure_parent_dir()` | L5545 | 2 |
| `_slice_file_lines` | `_slice_file_lines()` | L5557 | 2 |
| `_tool_read_file` | `_tool_read_file()` | L5568 | 0 |
| `_tool_write_file` | `_tool_write_file()` | L5583 | 0 |
| `_count_substring_occurrences` | `_count_substring_occurrences()` | L5600 | 2 |
| `_edit_file_by_target` | `_edit_file_by_target()` | L5611 | 2 |
| `_expected_line_slice` | `_expected_line_slice()` | L5635 | 2 |
| `_compute_relocated_range` | `_compute_relocated_range()` | L5643 | 2 |
| `_relocate_target_lines` | `_relocate_target_lines()` | L5653 | 2 |
| `_validate_edit_line_bounds` | `_validate_edit_line_bounds()` | L5676 | 2 |
| `_apply_line_edit` | `_apply_line_edit()` | L5685 | 2 |
| `_edit_file_by_range` | `_edit_file_by_range()` | L5702 | 2 |
| `_tool_edit_file` | `_tool_edit_file()` | L5722 | 0 |
| `_tool_list_dir` | `_tool_list_dir()` | L5742 | 0 |
| `_grep_scan_file` | `_grep_scan_file()` | L5760 | 2 |
| `_tool_grep` | `_tool_grep()` | L5786 | 0 |
| `_tool_glob` | `_tool_glob()` | L5866 | 0 |
| `_shell_hires_time` | `_shell_hires_time()` | L5919 | 4 |
| `_kill_process_tree` | `_kill_process_tree()` | L5923 | 4 |
| `_truncate_output` | `_truncate_output()` | L5935 | 4 |
| `_slurp_temp_output` | `_slurp_temp_output()` | L5951 | 2 |
| `_execute_shell_fallback` | `_execute_shell_fallback()` | L5969 | 2 |
| `_wait_forked_child` | `_wait_forked_child()` | L5993 | 4 |
| `_execute_shell_command` | `_execute_shell_command()` | L6014 | 2 |
| `_tool_run_shell` | `_tool_run_shell()` | L6046 | 0 |
| `_tool_fetch_url` | `_tool_fetch_url()` | L6066 | 0 |
| `confirm` | `confirm()` | L6304 | 8 |
| `confirm_tool` | `confirm_tool()` | L6311 | 14 |
| `get_subagent_tools` | `get_subagent_tools()` | L6323 | 2 |
| `format_tool_result` | `format_tool_result()` | L6352 | 6 |
| `_tool_invoke_subagent` | `_tool_invoke_subagent()` | L6365 | 0 |
| `_tool_mcp_read_resource` | `_tool_mcp_read_resource()` | L6373 | 0 |
| `run_tool` | `run_tool()` | L6391 | 4 |
| `_dispatch_tool` | `_dispatch_tool()` | L6407 | 2 |
| `_normalize_subagent_type` | `_normalize_subagent_type()` | L6422 | 2 |
| `_resolve_subagent_model` | `_resolve_subagent_model()` | L6427 | 2 |
| `_extract_subagent_turn_blocks` | `_extract_subagent_turn_blocks()` | L6440 | 2 |
| `_build_subagent_continuation_prompt` | `_build_subagent_continuation_prompt()` | L6455 | 2 |
| `_execute_subagent_tool_call` | `_execute_subagent_tool_call()` | L6462 | 2 |
| `_run_subagent_tool_calls` | `_run_subagent_tool_calls()` | L6474 | 2 |
| `_finish_subagent_with_status` | `_finish_subagent_with_status()` | L6499 | 4 |
| `_handle_subagent_error` | `_handle_subagent_error()` | L6506 | 2 |
| `_fetch_subagent_turn` | `_fetch_subagent_turn()` | L6512 | 2 |
| `_finalize_subagent_text` | `_finalize_subagent_text()` | L6534 | 2 |
| `_format_subagent_max_turns_summary` | `_format_subagent_max_turns_summary()` | L6540 | 2 |
| `_can_continue_subagent` | `_can_continue_subagent()` | L6546 | 2 |
| `_inject_subagent_turn_warning` | `_inject_subagent_turn_warning()` | L6554 | 2 |
| `run_subagent` | `run_subagent()` | L6562 | 2 |
| `get_mcp_config_path` | `get_mcp_config_path()` | L6660 | 4 |
| `_normalize_mcp_headers` | `_normalize_mcp_headers()` | L6681 | 2 |
| `_trim_mcp_scalar` | `_trim_mcp_scalar()` | L6702 | 6 |
| `_parse_stdio_server_entry` | `_parse_stdio_server_entry()` | L6711 | 2 |
| `_parse_mcp_server_entry` | `_parse_mcp_server_entry()` | L6740 | 2 |
| `parse_mcp_config` | `parse_mcp_config()` | L6776 | 2 |
| `mcp_read_file` | `mcp_read_file()` | L6802 | 2 |
| `load_mcp_config` | `load_mcp_config()` | L6819 | 4 |
| `_serialize_mcp_server_entry` | `_serialize_mcp_server_entry()` | L6871 | 2 |
| `save_mcp_config` | `save_mcp_config()` | L6898 | 4 |
| `_mcp_client_info` | `_mcp_client_info()` | L6942 | 4 |
| `mcp_build_meta` | `mcp_build_meta()` | L6950 | 4 |
| `_mcp_should_attach_meta` | `_mcp_should_attach_meta()` | L6963 | 2 |
| `mcp_build_request` | `mcp_build_request()` | L6976 | 18 |
| `mcp_build_notification` | `mcp_build_notification()` | L6999 | 2 |
| `mcp_build_discover_request` | `mcp_build_discover_request()` | L7012 | 2 |
| `mcp_build_init_request` | `mcp_build_init_request()` | L7022 | 2 |
| `mcp_build_init_notification` | `mcp_build_init_notification()` | L7038 | 2 |
| `mcp_build_tools_list_request` | `mcp_build_tools_list_request()` | L7043 | 0 |
| `mcp_build_tools_call_request` | `mcp_build_tools_call_request()` | L7050 | 2 |
| `mcp_build_tasks_get_request` | `mcp_build_tasks_get_request()` | L7059 | 2 |
| `mcp_build_tasks_cancel_request` | `mcp_build_tasks_cancel_request()` | L7066 | 2 |
| `mcp_build_tasks_update_request` | `mcp_build_tasks_update_request()` | L7073 | 2 |
| `mcp_build_skills_list_request` | `mcp_build_skills_list_request()` | L7082 | 0 |
| `mcp_build_resources_read_request` | `mcp_build_resources_read_request()` | L7089 | 2 |
| `_mcp_extract_sse_data` | `_mcp_extract_sse_data()` | L7096 | 4 |
| `mcp_parse_response` | `mcp_parse_response()` | L7113 | 0 |
| `mcp_normalize_tool_schema` | `mcp_normalize_tool_schema()` | L7152 | 2 |
| `mcp_normalize_tool` | `mcp_normalize_tool()` | L7177 | 2 |
| `_mcp_get_curl` | `_mcp_get_curl()` | L7207 | 2 |
| `_mcp_get_cacert` | `_mcp_get_cacert()` | L7216 | 2 |
| `_mcp_quote` | `_mcp_quote()` | L7225 | 0 |
| `_mcp_protocol_version` | `_mcp_protocol_version()` | L7232 | 2 |
| `_mcp_prepare_headers` | `_mcp_prepare_headers()` | L7241 | 2 |
| `_mcp_write_curl_config` | `_mcp_write_curl_config()` | L7268 | 2 |
| `_mcp_extract_session_id` | `_mcp_extract_session_id()` | L7292 | 2 |
| `_mcp_format_result` | `_mcp_format_result()` | L7311 | 2 |
| `mcp_http_post` | `mcp_http_post()` | L7382 | 2 |
| `_mcp_is_stdio_server` | `_mcp_is_stdio_server()` | L7536 | 10 |
| `mcp_transport_send` | `mcp_transport_send()` | L7548 | 14 |
| `_mcp_stdio_resolve_server` | `_mcp_stdio_resolve_server()` | L7563 | 8 |
| `_mcp_stdio_close_handle` | `_mcp_stdio_close_handle()` | L7572 | 4 |
| `_mcp_stdio_reap_pid` | `_mcp_stdio_reap_pid()` | L7580 | 2 |
| `mcp_stdio_close` | `mcp_stdio_close()` | L7604 | 8 |
| `_mcp_stdio_exec_child` | `_mcp_stdio_exec_child()` | L7622 | 2 |
| `_mcp_stdio_close_fhs` | `_mcp_stdio_close_fhs()` | L7663 | 2 |
| `mcp_stdio_spawn` | `mcp_stdio_spawn()` | L7669 | 2 |
| `_mcp_stdio_now` | `_mcp_stdio_now()` | L7718 | 2 |
| `_mcp_stdio_make_error` | `_mcp_stdio_make_error()` | L7722 | 6 |
| `_mcp_stdio_return_error` | `_mcp_stdio_return_error()` | L7731 | 2 |
| `_mcp_stdio_encode_payload` | `_mcp_stdio_encode_payload()` | L7738 | 4 |
| `_mcp_stdio_write_line` | `_mcp_stdio_write_line()` | L7756 | 4 |
| `_mcp_stdio_drain_stderr` | `_mcp_stdio_drain_stderr()` | L7779 | 4 |
| `_mcp_stdio_drain_available_stderr` | `_mcp_stdio_drain_available_stderr()` | L7797 | 4 |
| `_mcp_stdio_stderr_suffix` | `_mcp_stdio_stderr_suffix()` | L7814 | 6 |
| `_mcp_stdio_extract_line` | `_mcp_stdio_extract_line()` | L7827 | 2 |
| `_mcp_stdio_handle_server_request` | `_mcp_stdio_handle_server_request()` | L7839 | 2 |
| `_mcp_stdio_process_buffered_lines` | `_mcp_stdio_process_buffered_lines()` | L7864 | 2 |
| `_mcp_stdio_poll_once` | `_mcp_stdio_poll_once()` | L7883 | 2 |
| `_mcp_stdio_wait_response` | `_mcp_stdio_wait_response()` | L7918 | 2 |
| `mcp_stdio_send` | `mcp_stdio_send()` | L7946 | 2 |
| `mcp_unregister_server_tools` | `mcp_unregister_server_tools()` | L8006 | 4 |
| `mcp_unregister_server_skills` | `mcp_unregister_server_skills()` | L8035 | 4 |
| `mcp_disconnect_server` | `mcp_disconnect_server()` | L8047 | 6 |
| `mcp_disconnect_all` | `mcp_disconnect_all()` | L8063 | 2 |
| `_mcp_fetch_paginated` | `_mcp_fetch_paginated()` | L8071 | 4 |
| `_mcp_fetch_server_tools` | `_mcp_fetch_server_tools()` | L8101 | 2 |
| `_mcp_cap_enabled` | `_mcp_cap_enabled()` | L8106 | 2 |
| `_mcp_server_supports_skills` | `_mcp_server_supports_skills()` | L8114 | 2 |
| `_mcp_fetch_server_skills` | `_mcp_fetch_server_skills()` | L8134 | 2 |
| `_mcp_extract_error_msg` | `_mcp_extract_error_msg()` | L8139 | 14 |
| `_mcp_apply_handshake_metadata` | `_mcp_apply_handshake_metadata()` | L8148 | 4 |
| `_mcp_is_discover_unsupported` | `_mcp_is_discover_unsupported()` | L8166 | 2 |
| `_mcp_handshake_1x` | `_mcp_handshake_1x()` | L8184 | 2 |
| `_mcp_handshake` | `_mcp_handshake()` | L8202 | 2 |
| `mcp_connect_server` | `mcp_connect_server()` | L8228 | 6 |
| `_mcp_format_content_item` | `_mcp_format_content_item()` | L8305 | 2 |
| `mcp_format_call_result` | `mcp_format_call_result()` | L8332 | 6 |
| `_mcp_poll_interval_sec` | `_mcp_poll_interval_sec()` | L8366 | 2 |
| `_mcp_format_task_terminal` | `_mcp_format_task_terminal()` | L8376 | 2 |
| `_mcp_coerce_elicit_value` | `_mcp_coerce_elicit_value()` | L8399 | 2 |
| `_mcp_prompt_form_field` | `_mcp_prompt_form_field()` | L8425 | 2 |
| `_mcp_elicit_form` | `_mcp_elicit_form()` | L8456 | 2 |
| `_mcp_elicit_url` | `_mcp_elicit_url()` | L8476 | 2 |
| `mcp_handle_elicitation` | `mcp_handle_elicitation()` | L8491 | 4 |
| `_mcp_cancel_task` | `_mcp_cancel_task()` | L8510 | 2 |
| `_mcp_poll_task` | `_mcp_poll_task()` | L8518 | 2 |
| `mcp_execute_tool` | `mcp_execute_tool()` | L8576 | 2 |
| `_mcp_format_resource_result` | `_mcp_format_resource_result()` | L8619 | 2 |
| `mcp_read_resource` | `mcp_read_resource()` | L8643 | 2 |
| `mcp_init_all` | `mcp_init_all()` | L8678 | 2 |
| `_mcp_cmd_help` | `_mcp_cmd_help()` | L8696 | 2 |
| `_mcp_format_server_proto` | `_mcp_format_server_proto()` | L8710 | 2 |
| `_mcp_format_named_count` | `_mcp_format_named_count()` | L8720 | 2 |
| `_mcp_format_server_target` | `_mcp_format_server_target()` | L8729 | 2 |
| `_mcp_cmd_list` | `_mcp_cmd_list()` | L8743 | 2 |
| `_mcp_tokenize_args` | `_mcp_tokenize_args()` | L8772 | 2 |
| `_mcp_parse_http_headers` | `_mcp_parse_http_headers()` | L8807 | 2 |
| `_mcp_parse_stdio_add_tokens` | `_mcp_parse_stdio_add_tokens()` | L8826 | 2 |
| `_mcp_print_add_usage` | `_mcp_print_add_usage()` | L8875 | 2 |
| `_mcp_cmd_add` | `_mcp_cmd_add()` | L8881 | 2 |
| `_mcp_cmd_remove` | `_mcp_cmd_remove()` | L8944 | 2 |
| `_mcp_cmd_refresh` | `_mcp_cmd_refresh()` | L8967 | 2 |
| `_mcp_cmd_skills` | `_mcp_cmd_skills()` | L8987 | 2 |
| `handle_mcp_command` | `handle_mcp_command()` | L9009 | 2 |
| `_has_hires_time` | `_has_hires_time()` | L9047 | 2 |
| `_hires_time` | `_hires_time()` | L9048 | 4 |
| `_debug_log` | `_debug_log()` | L9056 | 6 |
| `_utf8_char_len` | `_utf8_char_len()` | L9079 | 2 |
| `_char_width` | `_char_width()` | L9090 | 6 |
| `_display_width_chars` | `_display_width_chars()` | L9103 | 6 |
| `_display_width` | `_display_width()` | L9112 | 0 |
| `_term_size` | `_term_size()` | L9130 | 6 |
| `_is_cached_term_valid` | `_is_cached_term_valid()` | L9152 | 2 |
| `_read_cpr_number` | `_read_cpr_number()` | L9156 | 2 |
| `_query_cursor_pos` | `_query_cursor_pos()` | L9180 | 4 |
| `_query_cursor_row` | `_query_cursor_row()` | L9220 | 4 |
| `_probe_terminal_size` | `_probe_terminal_size()` | L9236 | 2 |
| `_is_legacy_darwin` | `_is_legacy_darwin()` | L9268 | 2 |
| `_should_probe_terminal_size` | `_should_probe_terminal_size()` | L9280 | 2 |
| `_resolve_terminal_geometry` | `_resolve_terminal_geometry()` | L9289 | 2 |
| `_walk_position` | `_walk_position()` | L9319 | 2 |
| `read_line_interactive` | `read_line_interactive()` | L9350 | 10 |
| `read_secret_or_cancel` | `read_secret_or_cancel()` | L9701 | 4 |
| `read_line_or_cancel` | `read_line_or_cancel()` | L9708 | 2 |
| `_read_prompt_or_cancel` | `_read_prompt_or_cancel()` | L9713 | 4 |
| `_visible_width` | `_visible_width()` | L9766 | 8 |
| `_get_markdown_term_cols` | `_get_markdown_term_cols()` | L9775 | 2 |
| `_sum_widths` | `_sum_widths()` | L9789 | 2 |
| `_lock_narrow_columns` | `_lock_narrow_columns()` | L9796 | 2 |
| `_balance_col_remainder` | `_balance_col_remainder()` | L9816 | 2 |
| `_distribute_wide_columns` | `_distribute_wide_columns()` | L9845 | 2 |
| `_allocate_table_col_widths` | `_allocate_table_col_widths()` | L9860 | 2 |
| `_update_active_sgr` | `_update_active_sgr()` | L9876 | 2 |
| `_break_long_token` | `_break_long_token()` | L9886 | 2 |
| `_wrap_words_raw` | `_wrap_words_raw()` | L9915 | 2 |
| `_wrap_table_cell` | `_wrap_table_cell()` | L9954 | 4 |
| `_split_table_row` | `_split_table_row()` | L9972 | 2 |
| `_parse_table_alignment` | `_parse_table_alignment()` | L9980 | 2 |
| `_align_cell` | `_align_cell()` | L9999 | 4 |
| `_format_table_row_cells` | `_format_table_row_cells()` | L10016 | 2 |
| `_render_wrapped_grid_row` | `_render_wrapped_grid_row()` | L10032 | 2 |
| `_collect_table_metrics` | `_collect_table_metrics()` | L10054 | 2 |
| `_resolve_card_headers` | `_resolve_card_headers()` | L10071 | 2 |
| `_render_markdown_table_cards` | `_render_markdown_table_cards()` | L10083 | 2 |
| `_max_row_cols` | `_max_row_cols()` | L10113 | 2 |
| `_assemble_grid_table` | `_assemble_grid_table()` | L10122 | 2 |
| `_render_markdown_table` | `_render_markdown_table()` | L10137 | 2 |
| `_md_color` | `_md_color()` | L10160 | 18 |
| `_format_link_span` | `_format_link_span()` | L10165 | 2 |
| `format_inline_markdown` | `format_inline_markdown()` | L10173 | 10 |
| `_format_header_line` | `_format_header_line()` | L10210 | 2 |
| `_format_blockquote_line` | `_format_blockquote_line()` | L10229 | 2 |
| `_format_list_line` | `_format_list_line()` | L10240 | 2 |
| `_format_block_line` | `_format_block_line()` | L10265 | 2 |
| `_format_code_block_line` | `_format_code_block_line()` | L10294 | 0 |
| `_format_code_fence_header` | `_format_code_fence_header()` | L10301 | 2 |
| `_flush_markdown_table_buf` | `_flush_markdown_table_buf()` | L10309 | 2 |
| `render_markdown` | `render_markdown()` | L10316 | 4 |
| `_init_standalone_markdown_colors` | `_init_standalone_markdown_colors()` | L10350 | 0 |
| `extract_basename` | `extract_basename()` | L10393 | 6 |
| `truncate_text` | `truncate_text()` | L10404 | 14 |
| `_format_line_range` | `_format_line_range()` | L10419 | 4 |
| `_summary_file_base` | `_summary_file_base()` | L10434 | 6 |
| `_summary_read_file` | `_summary_read_file()` | L10440 | 0 |
| `_summary_write_file` | `_summary_write_file()` | L10446 | 0 |
| `_summary_edit_file` | `_summary_edit_file()` | L10454 | 0 |
| `_summary_run_shell` | `_summary_run_shell()` | L10464 | 0 |
| `_summary_list_dir` | `_summary_list_dir()` | L10470 | 0 |
| `_summary_pattern_and_path` | `_summary_pattern_and_path()` | L10476 | 4 |
| `_summary_grep` | `_summary_grep()` | L10486 | 0 |
| `_summary_glob` | `_summary_glob()` | L10487 | 0 |
| `_format_subagent_tag` | `_format_subagent_tag()` | L10489 | 4 |
| `_summary_invoke_subagent` | `_summary_invoke_subagent()` | L10494 | 0 |
| `_summary_fetch_url` | `_summary_fetch_url()` | L10504 | 0 |
| `_summary_generic_tool` | `_summary_generic_tool()` | L10510 | 0 |
| `format_tool_summary` | `format_tool_summary()` | L10534 | 4 |
| `format_tool_call` | `format_tool_call()` | L10544 | 2 |
| `tool_call_gap` | `tool_call_gap()` | L10554 | 2 |
| `format_thinking_status` | `format_thinking_status()` | L10559 | 4 |
| `finalize_thinking_line` | `finalize_thinking_line()` | L10569 | 2 |
| `clear_thinking_line` | `clear_thinking_line()` | L10574 | 8 |
| `_can_show_startup_status` | `_can_show_startup_status()` | L10581 | 6 |
| `_format_startup_status_line` | `_format_startup_status_line()` | L10589 | 4 |
| `startup_status_step` | `startup_status_step()` | L10596 | 4 |
| `startup_status_update_last` | `startup_status_update_last()` | L10605 | 2 |
| `startup_status_clear` | `startup_status_clear()` | L10614 | 2 |
| `format_retry_status` | `format_retry_status()` | L10626 | 2 |
| `format_subagent_start` | `format_subagent_start()` | L10635 | 2 |
| `format_subagent_tool_call` | `format_subagent_tool_call()` | L10645 | 2 |
| `format_subagent_finish` | `format_subagent_finish()` | L10654 | 4 |
| `slow_print` | `slow_print()` | L10664 | 2 |
| `show_banner` | `show_banner()` | L10691 | 2 |
| `format_duration` | `format_duration()` | L10762 | 2 |
| `format_number_comma` | `format_number_comma()` | L10784 | 8 |
| `_format_stats_header` | `_format_stats_header()` | L10797 | 2 |
| `_format_stats_activity` | `_format_stats_activity()` | L10824 | 2 |
| `_format_stats_tokens` | `_format_stats_tokens()` | L10844 | 2 |
| `_format_stats_tools` | `_format_stats_tools()` | L10869 | 2 |
| `_format_stats_compaction` | `_format_stats_compaction()` | L10891 | 2 |
| `format_session_stats` | `format_session_stats()` | L10906 | 2 |
| `_extract_message_text_preview` | `_extract_message_text_preview()` | L10924 | 2 |
| `_find_recent_session_exchanges` | `_find_recent_session_exchanges()` | L10951 | 2 |
| `format_session_resume_summary` | `format_session_resume_summary()` | L10994 | 4 |
| `_decode_cli_utf8` | `_decode_cli_utf8()` | L11045 | 2 |
| `_consume_cli_value` | `_consume_cli_value()` | L11053 | 2 |
| `parse_cli_args` | `parse_cli_args()` | L11063 | 2 |
| `_activate_resumed_session` | `_activate_resumed_session()` | L11094 | 2 |
| `_find_latest_cwd_session_id` | `_find_latest_cwd_session_id()` | L11106 | 2 |
| `init_startup_session` | `init_startup_session()` | L11115 | 2 |
| `run_prompt_mode` | `run_prompt_mode()` | L11155 | 2 |
| `handle_openai_switch` | `handle_openai_switch()` | L11174 | 2 |
| `init_application` | `init_application()` | L11259 | 2 |
| `complete_interrupted_tool_results` | `complete_interrupted_tool_results()` | L11337 | 2 |
| `_handle_request_interrupt` | `_handle_request_interrupt()` | L11360 | 2 |
| `_execute_response_blocks` | `_execute_response_blocks()` | L11373 | 2 |
| `run_request_loop` | `run_request_loop()` | L11402 | 2 |
| `execute_user_turn` | `execute_user_turn()` | L11459 | 2 |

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

## [`src/cli.pl`](../src/cli.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_decode_cli_utf8` | `_decode_cli_utf8()` | L4 | 2 |
| `_consume_cli_value` | `_consume_cli_value()` | L12 | 2 |
| `parse_cli_args` | `parse_cli_args()` | L22 | 2 |
| `_activate_resumed_session` | `_activate_resumed_session()` | L53 | 2 |
| `_find_latest_cwd_session_id` | `_find_latest_cwd_session_id()` | L65 | 2 |
| `init_startup_session` | `init_startup_session()` | L74 | 2 |
| `run_prompt_mode` | `run_prompt_mode()` | L114 | 2 |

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
| `cursor_show` | `cursor_show()` | L264 | 16 |
| `configure_provider` | `configure_provider()` | L331 | 6 |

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

## [`src/interrupt.pl`](../src/interrupt.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_interrupt_now` | `_interrupt_now()` | L13 | 4 |
| `begin_interrupt_watch` | `begin_interrupt_watch()` | L17 | 2 |
| `end_interrupt_watch` | `end_interrupt_watch()` | L40 | 4 |
| `is_interrupt_watch_active` | `is_interrupt_watch_active()` | L52 | 2 |
| `is_interrupted` | `is_interrupted()` | L56 | 0 |
| `trigger_interrupt` | `trigger_interrupt()` | L60 | 2 |
| `_read_watch_byte` | `_read_watch_byte()` | L65 | 6 |
| `_consume_escape_sequence` | `_consume_escape_sequence()` | L79 | 2 |
| `_handle_esc_byte` | `_handle_esc_byte()` | L96 | 2 |
| `check_interrupt` | `check_interrupt()` | L112 | 10 |
| `die_if_interrupted` | `die_if_interrupted()` | L134 | 20 |
| `is_interrupt_error` | `is_interrupt_error()` | L139 | 10 |
| `interruptible_sleep` | `interruptible_sleep()` | L145 | 6 |

## [`src/json.pl`](../src/json.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `encode` | `encode()` | L7 | 49 |
| `encode_string` | `encode_string()` | L36 | 2 |
| `decode` | `decode()` | L48 | 53 |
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
| `init_application` | `init_application()` | L88 | 2 |
| `complete_interrupted_tool_results` | `complete_interrupted_tool_results()` | L166 | 2 |
| `_handle_request_interrupt` | `_handle_request_interrupt()` | L189 | 2 |
| `_execute_response_blocks` | `_execute_response_blocks()` | L202 | 2 |
| `run_request_loop` | `run_request_loop()` | L231 | 2 |
| `execute_user_turn` | `execute_user_turn()` | L288 | 2 |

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
| `_mcp_format_server_proto` | `_mcp_format_server_proto()` | L17 | 2 |
| `_mcp_format_named_count` | `_mcp_format_named_count()` | L27 | 2 |
| `_mcp_format_server_target` | `_mcp_format_server_target()` | L36 | 2 |
| `_mcp_cmd_list` | `_mcp_cmd_list()` | L50 | 2 |
| `_mcp_tokenize_args` | `_mcp_tokenize_args()` | L79 | 2 |
| `_mcp_parse_http_headers` | `_mcp_parse_http_headers()` | L114 | 2 |
| `_mcp_parse_stdio_add_tokens` | `_mcp_parse_stdio_add_tokens()` | L133 | 2 |
| `_mcp_print_add_usage` | `_mcp_print_add_usage()` | L182 | 2 |
| `_mcp_cmd_add` | `_mcp_cmd_add()` | L188 | 2 |
| `_mcp_cmd_remove` | `_mcp_cmd_remove()` | L251 | 2 |
| `_mcp_cmd_refresh` | `_mcp_cmd_refresh()` | L274 | 2 |
| `_mcp_cmd_skills` | `_mcp_cmd_skills()` | L294 | 2 |
| `handle_mcp_command` | `handle_mcp_command()` | L316 | 2 |

## [`src/mcp_client.pl`](../src/mcp_client.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `mcp_unregister_server_tools` | `mcp_unregister_server_tools()` | L4 | 4 |
| `mcp_unregister_server_skills` | `mcp_unregister_server_skills()` | L33 | 4 |
| `mcp_disconnect_server` | `mcp_disconnect_server()` | L45 | 6 |
| `mcp_disconnect_all` | `mcp_disconnect_all()` | L61 | 2 |
| `_mcp_fetch_paginated` | `_mcp_fetch_paginated()` | L69 | 4 |
| `_mcp_fetch_server_tools` | `_mcp_fetch_server_tools()` | L99 | 2 |
| `_mcp_cap_enabled` | `_mcp_cap_enabled()` | L104 | 2 |
| `_mcp_server_supports_skills` | `_mcp_server_supports_skills()` | L112 | 2 |
| `_mcp_fetch_server_skills` | `_mcp_fetch_server_skills()` | L132 | 2 |
| `_mcp_extract_error_msg` | `_mcp_extract_error_msg()` | L137 | 14 |
| `_mcp_apply_handshake_metadata` | `_mcp_apply_handshake_metadata()` | L146 | 4 |
| `_mcp_is_discover_unsupported` | `_mcp_is_discover_unsupported()` | L164 | 2 |
| `_mcp_handshake_1x` | `_mcp_handshake_1x()` | L182 | 2 |
| `_mcp_handshake` | `_mcp_handshake()` | L200 | 2 |
| `mcp_connect_server` | `mcp_connect_server()` | L226 | 6 |

## [`src/mcp_config.pl`](../src/mcp_config.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `get_mcp_config_path` | `get_mcp_config_path()` | L17 | 4 |
| `_normalize_mcp_headers` | `_normalize_mcp_headers()` | L38 | 2 |
| `_trim_mcp_scalar` | `_trim_mcp_scalar()` | L59 | 6 |
| `_parse_stdio_server_entry` | `_parse_stdio_server_entry()` | L68 | 2 |
| `_parse_mcp_server_entry` | `_parse_mcp_server_entry()` | L97 | 2 |
| `parse_mcp_config` | `parse_mcp_config()` | L133 | 2 |
| `mcp_read_file` | `mcp_read_file()` | L159 | 2 |
| `load_mcp_config` | `load_mcp_config()` | L176 | 4 |
| `_serialize_mcp_server_entry` | `_serialize_mcp_server_entry()` | L228 | 2 |
| `save_mcp_config` | `save_mcp_config()` | L255 | 4 |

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
| `mcp_handle_elicitation` | `mcp_handle_elicitation()` | L190 | 4 |
| `_mcp_cancel_task` | `_mcp_cancel_task()` | L209 | 2 |
| `_mcp_poll_task` | `_mcp_poll_task()` | L217 | 2 |
| `mcp_execute_tool` | `mcp_execute_tool()` | L275 | 2 |
| `_mcp_format_resource_result` | `_mcp_format_resource_result()` | L318 | 2 |
| `mcp_read_resource` | `mcp_read_resource()` | L342 | 2 |
| `mcp_init_all` | `mcp_init_all()` | L377 | 2 |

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

## [`src/mcp_stdio.pl`](../src/mcp_stdio.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_mcp_stdio_resolve_server` | `_mcp_stdio_resolve_server()` | L6 | 8 |
| `_mcp_stdio_close_handle` | `_mcp_stdio_close_handle()` | L15 | 4 |
| `_mcp_stdio_reap_pid` | `_mcp_stdio_reap_pid()` | L23 | 2 |
| `mcp_stdio_close` | `mcp_stdio_close()` | L47 | 8 |
| `_mcp_stdio_exec_child` | `_mcp_stdio_exec_child()` | L65 | 2 |
| `_mcp_stdio_close_fhs` | `_mcp_stdio_close_fhs()` | L106 | 2 |
| `mcp_stdio_spawn` | `mcp_stdio_spawn()` | L112 | 2 |
| `_mcp_stdio_now` | `_mcp_stdio_now()` | L161 | 2 |
| `_mcp_stdio_make_error` | `_mcp_stdio_make_error()` | L165 | 6 |
| `_mcp_stdio_return_error` | `_mcp_stdio_return_error()` | L174 | 2 |
| `_mcp_stdio_encode_payload` | `_mcp_stdio_encode_payload()` | L181 | 4 |
| `_mcp_stdio_write_line` | `_mcp_stdio_write_line()` | L199 | 4 |
| `_mcp_stdio_drain_stderr` | `_mcp_stdio_drain_stderr()` | L222 | 4 |
| `_mcp_stdio_drain_available_stderr` | `_mcp_stdio_drain_available_stderr()` | L240 | 4 |
| `_mcp_stdio_stderr_suffix` | `_mcp_stdio_stderr_suffix()` | L257 | 6 |
| `_mcp_stdio_extract_line` | `_mcp_stdio_extract_line()` | L270 | 2 |
| `_mcp_stdio_handle_server_request` | `_mcp_stdio_handle_server_request()` | L282 | 2 |
| `_mcp_stdio_process_buffered_lines` | `_mcp_stdio_process_buffered_lines()` | L307 | 2 |
| `_mcp_stdio_poll_once` | `_mcp_stdio_poll_once()` | L326 | 2 |
| `_mcp_stdio_wait_response` | `_mcp_stdio_wait_response()` | L361 | 2 |
| `mcp_stdio_send` | `mcp_stdio_send()` | L389 | 2 |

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
| `mcp_http_post` | `mcp_http_post()` | L180 | 2 |
| `_mcp_is_stdio_server` | `_mcp_is_stdio_server()` | L334 | 10 |
| `mcp_transport_send` | `mcp_transport_send()` | L346 | 14 |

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
| `_tool_boundaries_rules` | `_tool_boundaries_rules()` | L77 | 0 |
| `_main_intro` | `_main_intro()` | L120 | 4 |
| `_plan_intro` | `_plan_intro()` | L136 | 4 |
| `_build_intro` | `_build_intro()` | L152 | 4 |
| `_compose_prompt_rules` | `_compose_prompt_rules()` | L167 | 4 |
| `get_subagent_base_prompt` | `get_subagent_base_prompt()` | L185 | 0 |
| `_resolve_prompt_system_info` | `_resolve_prompt_system_info()` | L191 | 2 |
| `_resolve_prompt_os_cpu` | `_resolve_prompt_os_cpu()` | L203 | 4 |
| `_resolve_prompt_env_rules` | `_resolve_prompt_env_rules()` | L215 | 4 |
| `_append_project_context` | `_append_project_context()` | L223 | 4 |
| `build_system_prompt` | `build_system_prompt()` | L236 | 2 |
| `build_subagent_prompt` | `build_subagent_prompt()` | L244 | 2 |
| `get_subagent_system_prompt` | `get_subagent_system_prompt()` | L256 | 2 |
| `get_subagent_initial_prompt` | `get_subagent_initial_prompt()` | L264 | 2 |
| `get_subagent_countdown_note` | `get_subagent_countdown_note()` | L270 | 4 |
| `get_subagent_graceful_exit_warning` | `get_subagent_graceful_exit_warning()` | L275 | 2 |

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
| `get_current_datetime_string` | `get_current_datetime_string()` | L223 | 0 |
| `get_current_date_string` | `get_current_date_string()` | L235 | 2 |
| `get_effective_system_prompt` | `get_effective_system_prompt()` | L246 | 6 |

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
| `get_current_session` | `get_current_session()` | L146 | 6 |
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
| `list_sessions` | `list_sessions()` | L304 | 2 |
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
| `_finish_subagent_with_status` | `_finish_subagent_with_status()` | L80 | 4 |
| `_handle_subagent_error` | `_handle_subagent_error()` | L87 | 2 |
| `_fetch_subagent_turn` | `_fetch_subagent_turn()` | L93 | 2 |
| `_finalize_subagent_text` | `_finalize_subagent_text()` | L115 | 2 |
| `_format_subagent_max_turns_summary` | `_format_subagent_max_turns_summary()` | L121 | 2 |
| `_can_continue_subagent` | `_can_continue_subagent()` | L127 | 2 |
| `_inject_subagent_turn_warning` | `_inject_subagent_turn_warning()` | L135 | 2 |
| `run_subagent` | `run_subagent()` | L143 | 2 |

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
| `read_secret_or_cancel` | `read_secret_or_cancel()` | L362 | 4 |
| `read_line_or_cancel` | `read_line_or_cancel()` | L369 | 2 |
| `_read_prompt_or_cancel` | `_read_prompt_or_cancel()` | L374 | 4 |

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
| `_display_width` | `_display_width()` | L73 | 0 |
| `_term_size` | `_term_size()` | L91 | 6 |
| `_is_cached_term_valid` | `_is_cached_term_valid()` | L113 | 2 |
| `_read_cpr_number` | `_read_cpr_number()` | L117 | 2 |
| `_query_cursor_pos` | `_query_cursor_pos()` | L141 | 4 |
| `_query_cursor_row` | `_query_cursor_row()` | L181 | 4 |
| `_probe_terminal_size` | `_probe_terminal_size()` | L197 | 2 |
| `_is_legacy_darwin` | `_is_legacy_darwin()` | L229 | 2 |
| `_should_probe_terminal_size` | `_should_probe_terminal_size()` | L241 | 2 |
| `_resolve_terminal_geometry` | `_resolve_terminal_geometry()` | L250 | 2 |
| `_walk_position` | `_walk_position()` | L280 | 2 |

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
| `get_subagent_tools` | `get_subagent_tools()` | L161 | 2 |
| `format_tool_result` | `format_tool_result()` | L190 | 6 |
| `_tool_invoke_subagent` | `_tool_invoke_subagent()` | L203 | 0 |
| `_tool_mcp_read_resource` | `_tool_mcp_read_resource()` | L211 | 0 |
| `run_tool` | `run_tool()` | L229 | 4 |
| `_dispatch_tool` | `_dispatch_tool()` | L245 | 2 |

## [`src/tools_exec.pl`](../src/tools_exec.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_shell_hires_time` | `_shell_hires_time()` | L3 | 4 |
| `_kill_process_tree` | `_kill_process_tree()` | L7 | 4 |
| `_truncate_output` | `_truncate_output()` | L19 | 4 |
| `_slurp_temp_output` | `_slurp_temp_output()` | L35 | 2 |
| `_execute_shell_fallback` | `_execute_shell_fallback()` | L53 | 2 |
| `_wait_forked_child` | `_wait_forked_child()` | L77 | 4 |
| `_execute_shell_command` | `_execute_shell_command()` | L98 | 2 |
| `_tool_run_shell` | `_tool_run_shell()` | L130 | 0 |
| `_tool_fetch_url` | `_tool_fetch_url()` | L150 | 0 |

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
| `_execute_curl` | `_execute_curl()` | L123 | 2 |
| `_decode_api_response` | `_decode_api_response()` | L155 | 2 |
| `_is_retryable_error` | `_is_retryable_error()` | L176 | 2 |
| `_call_api_once` | `_call_api_once()` | L187 | 2 |
| `call_api` | `call_api()` | L235 | 12 |
| `quote` | `quote()` | L268 | 4 |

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
| `clear_thinking_line` | `clear_thinking_line()` | L184 | 8 |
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
| `show_banner` | `show_banner()` | L301 | 2 |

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
