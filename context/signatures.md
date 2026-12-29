# Codebase Signatures & Symbol Index

Quick-reference catalog of function and method signatures, arguments, and return types.

## [`code-agent.pl`](../code-agent.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `env_lookup` | `env_lookup()` | L40 | 68 |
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
| `cursor_hide` | `cursor_hide()` | L257 | 8 |
| `cursor_show` | `cursor_show()` | L263 | 16 |
| `configure_provider` | `configure_provider()` | L330 | 6 |
| `term_status_set_headless` | `term_status_set_headless()` | L380 | 2 |
| `term_status_set_output` | `term_status_set_output()` | L386 | 0 |
| `term_status_state` | `term_status_state()` | L392 | 4 |
| `term_status_enabled` | `term_status_enabled()` | L396 | 4 |
| `_sanitize_osc_7501_msg` | `_sanitize_osc_7501_msg()` | L409 | 2 |
| `format_osc_7501` | `format_osc_7501()` | L423 | 2 |
| `term_status_set` | `term_status_set()` | L437 | 14 |
| `_term_status_msg_opts` | `_term_status_msg_opts()` | L452 | 10 |
| `term_status_idle` | `term_status_idle()` | L456 | 4 |
| `term_status_working` | `term_status_working()` | L461 | 2 |
| `term_status_blocked` | `term_status_blocked()` | L466 | 2 |
| `term_status_done` | `term_status_done()` | L472 | 2 |
| `term_status_error` | `term_status_error()` | L477 | 2 |
| `term_status_clear` | `term_status_clear()` | L482 | 6 |
| `term_status_with_blocked` | `term_status_with_blocked()` | L486 | 6 |
| `_first_nonempty_param` | `_first_nonempty_param()` | L512 | 14 |
| `resolve_path_param` | `resolve_path_param()` | L521 | 12 |
| `resolve_content_param` | `resolve_content_param()` | L526 | 8 |
| `resolve_command_param` | `resolve_command_param()` | L535 | 4 |
| `_first_positive_int_param` | `_first_positive_int_param()` | L540 | 8 |
| `resolve_timeout_param` | `resolve_timeout_param()` | L555 | 4 |
| `resolve_max_output_param` | `resolve_max_output_param()` | L560 | 4 |
| `_relative_search_path` | `_relative_search_path()` | L565 | 4 |
| `_glob_to_regex` | `_glob_to_regex()` | L579 | 4 |
| `_compile_search_regex` | `_compile_search_regex()` | L633 | 2 |
| `_format_ram` | `_format_ram()` | L662 | 2 |
| `_parse_bash_version` | `_parse_bash_version()` | L675 | 2 |
| `_format_cpu_info` | `_format_cpu_info()` | L689 | 2 |
| `_format_python_versions` | `_format_python_versions()` | L705 | 2 |
| `_detect_os` | `_detect_os()` | L730 | 2 |
| `_detect_host` | `_detect_host()` | L804 | 2 |
| `_detect_cpu_family` | `_detect_cpu_family()` | L812 | 2 |
| `_detect_cpu` | `_detect_cpu()` | L827 | 2 |
| `_detect_ram` | `_detect_ram()` | L871 | 2 |
| `_detect_bash` | `_detect_bash()` | L899 | 2 |
| `_detect_perl` | `_detect_perl()` | L904 | 2 |
| `_detect_python` | `_detect_python()` | L910 | 2 |
| `detect_system_info` | `detect_system_info()` | L966 | 3 |
| `clear_system_info_cache` | `clear_system_info_cache()` | L978 | 0 |
| `get_system_info_file` | `get_system_info_file()` | L998 | 5 |
| `load_system_info` | `load_system_info()` | L1010 | 2 |
| `save_system_info` | `save_system_info()` | L1033 | 1 |
| `_wrap_cell_text` | `_wrap_cell_text()` | L1086 | 2 |
| `format_system_info_table` | `format_system_info_table()` | L1113 | 3 |
| `get_default_system_info` | `get_default_system_info()` | L1164 | 6 |
| `get_system_info` | `get_system_info()` | L1176 | 4 |
| `_format_env_shell` | `_format_env_shell()` | L1200 | 2 |
| `_format_env_https` | `_format_env_https()` | L1227 | 2 |
| `_format_env_toolchain` | `_format_env_toolchain()` | L1249 | 2 |
| `format_system_environment_rules` | `format_system_environment_rules()` | L1263 | 2 |
| `_tool_boundaries_rules` | `_tool_boundaries_rules()` | L1371 | 0 |
| `_main_intro` | `_main_intro()` | L1414 | 4 |
| `_plan_intro` | `_plan_intro()` | L1430 | 4 |
| `_build_intro` | `_build_intro()` | L1446 | 4 |
| `_compose_prompt_rules` | `_compose_prompt_rules()` | L1461 | 4 |
| `get_subagent_base_prompt` | `get_subagent_base_prompt()` | L1479 | 0 |
| `_resolve_prompt_system_info` | `_resolve_prompt_system_info()` | L1485 | 2 |
| `_resolve_prompt_os_cpu` | `_resolve_prompt_os_cpu()` | L1497 | 4 |
| `_resolve_prompt_env_rules` | `_resolve_prompt_env_rules()` | L1509 | 4 |
| `_append_project_context` | `_append_project_context()` | L1517 | 4 |
| `build_system_prompt` | `build_system_prompt()` | L1530 | 2 |
| `build_subagent_prompt` | `build_subagent_prompt()` | L1538 | 2 |
| `get_subagent_system_prompt` | `get_subagent_system_prompt()` | L1550 | 2 |
| `get_subagent_initial_prompt` | `get_subagent_initial_prompt()` | L1558 | 2 |
| `get_subagent_countdown_note` | `get_subagent_countdown_note()` | L1564 | 4 |
| `get_subagent_graceful_exit_warning` | `get_subagent_graceful_exit_warning()` | L1569 | 2 |
| `read_agents_file` | `read_agents_file()` | L1588 | 2 |
| `_resolve_context_dirs` | `_resolve_context_dirs()` | L1601 | 4 |
| `_is_same_inode` | `_is_same_inode()` | L1610 | 4 |
| `get_agents_context` | `get_agents_context()` | L1621 | 2 |
| `_clean_yaml_scalar` | `_clean_yaml_scalar()` | L1647 | 2 |
| `_parse_frontmatter_block` | `_parse_frontmatter_block()` | L1659 | 2 |
| `_first_body_summary_line` | `_first_body_summary_line()` | L1684 | 2 |
| `parse_skill_frontmatter` | `parse_skill_frontmatter()` | L1696 | 2 |
| `_scan_skills_dir` | `_scan_skills_dir()` | L1726 | 2 |
| `discover_skills` | `discover_skills()` | L1747 | 2 |
| `_sanitize_skill_field` | `_sanitize_skill_field()` | L1760 | 2 |
| `get_skills_context` | `get_skills_context()` | L1769 | 2 |
| `get_current_datetime_string` | `get_current_datetime_string()` | L1806 | 0 |
| `get_current_date_string` | `get_current_date_string()` | L1818 | 2 |
| `get_effective_system_prompt` | `get_effective_system_prompt()` | L1829 | 6 |
| `_interrupt_now` | `_interrupt_now()` | L1876 | 4 |
| `begin_interrupt_watch` | `begin_interrupt_watch()` | L1880 | 2 |
| `end_interrupt_watch` | `end_interrupt_watch()` | L1903 | 4 |
| `is_interrupt_watch_active` | `is_interrupt_watch_active()` | L1915 | 4 |
| `is_interrupted` | `is_interrupted()` | L1919 | 0 |
| `trigger_interrupt` | `trigger_interrupt()` | L1923 | 2 |
| `_read_watch_byte` | `_read_watch_byte()` | L1928 | 6 |
| `_consume_escape_sequence` | `_consume_escape_sequence()` | L1942 | 2 |
| `_handle_esc_byte` | `_handle_esc_byte()` | L1959 | 2 |
| `check_interrupt` | `check_interrupt()` | L1975 | 12 |
| `die_if_interrupted` | `die_if_interrupted()` | L1997 | 20 |
| `is_interrupt_error` | `is_interrupt_error()` | L2002 | 10 |
| `interruptible_sleep` | `interruptible_sleep()` | L2008 | 6 |
| `encode` | `encode()` | L2039 | 51 |
| `encode_string` | `encode_string()` | L2068 | 2 |
| `decode` | `decode()` | L2080 | 57 |
| `_skip_ws` | `_skip_ws()` | L2088 | 6 |
| `_decode_value` | `_decode_value()` | L2094 | 6 |
| `_decode_object` | `_decode_object()` | L2130 | 2 |
| `_decode_array` | `_decode_array()` | L2155 | 2 |
| `_decode_string` | `_decode_string()` | L2176 | 4 |
| `_is_tty_active` | `_is_tty_active()` | L2256 | 10 |
| `_has_request_body` | `_has_request_body()` | L2261 | 4 |
| `_read_and_unlink` | `_read_and_unlink()` | L2267 | 6 |
| `_create_secure_tempfile` | `_create_secure_tempfile()` | L2283 | 8 |
| `_write_curl_config` | `_write_curl_config()` | L2301 | 2 |
| `_build_curl_cmd` | `_build_curl_cmd()` | L2330 | 4 |
| `_run_curl_sync` | `_run_curl_sync()` | L2335 | 2 |
| `_exec_curl_child` | `_exec_curl_child()` | L2342 | 2 |
| `_wait_curl_timer` | `_wait_curl_timer()` | L2354 | 2 |
| `_execute_curl` | `_execute_curl()` | L2376 | 2 |
| `_decode_api_response` | `_decode_api_response()` | L2408 | 2 |
| `_is_retryable_error` | `_is_retryable_error()` | L2429 | 2 |
| `_call_api_once` | `_call_api_once()` | L2440 | 2 |
| `call_api` | `call_api()` | L2488 | 12 |
| `quote` | `quote()` | L2521 | 4 |
| `build_headers` | `build_headers()` | L2535 | 6 |
| `build_request` | `build_request()` | L2549 | 6 |
| `_merge_consecutive_anthropic_messages` | `_merge_consecutive_anthropic_messages()` | L2558 | 2 |
| `build_request_anthropic` | `build_request_anthropic()` | L2585 | 2 |
| `_gemini_content_part` | `_gemini_content_part()` | L2618 | 2 |
| `_gemini_message_parts` | `_gemini_message_parts()` | L2663 | 2 |
| `build_request_gemini` | `build_request_gemini()` | L2676 | 2 |
| `_clean_gemini_schema` | `_clean_gemini_schema()` | L2700 | 0 |
| `_gemini_thinking_config` | `_gemini_thinking_config()` | L2812 | 2 |
| `_schema_fix_booleans` | `_schema_fix_booleans()` | L2828 | 2 |
| `build_request_openai` | `build_request_openai()` | L2850 | 2 |
| `_merge_consecutive_blocks` | `_merge_consecutive_blocks()` | L2919 | 2 |
| `parse_response` | `parse_response()` | L2940 | 6 |
| `_decode_openai_tool_args` | `_decode_openai_tool_args()` | L2955 | 2 |
| `parse_response_openai` | `parse_response_openai()` | L2971 | 2 |
| `parse_response_anthropic` | `parse_response_anthropic()` | L3002 | 2 |
| `_extract_thought_signature` | `_extract_thought_signature()` | L3012 | 2 |
| `_append_gemini_text_block` | `_append_gemini_text_block()` | L3022 | 2 |
| `parse_response_gemini` | `parse_response_gemini()` | L3035 | 2 |
| `has_thinking_block` | `has_thinking_block()` | L3073 | 4 |
| `is_response_truncated` | `is_response_truncated()` | L3082 | 2 |
| `extract_api_usage_anthropic` | `extract_api_usage_anthropic()` | L3107 | 2 |
| `extract_api_usage_gemini` | `extract_api_usage_gemini()` | L3119 | 2 |
| `extract_api_usage_openai` | `extract_api_usage_openai()` | L3137 | 2 |
| `extract_api_usage` | `extract_api_usage()` | L3154 | 2 |
| `fetch_models` | `fetch_models()` | L3177 | 2 |
| `_fetch_models_anthropic` | `_fetch_models_anthropic()` | L3209 | 2 |
| `_fetch_models_gemini` | `_fetch_models_gemini()` | L3241 | 2 |
| `_fetch_models_openai` | `_fetch_models_openai()` | L3284 | 2 |
| `gemini_key_setup` | `gemini_key_setup()` | L3332 | 2 |
| `_validate_gemini_key` | `_validate_gemini_key()` | L3419 | 0 |
| `_maybe_save_gemini_key` | `_maybe_save_gemini_key()` | L3455 | 0 |
| `_normalize_models` | `_normalize_models()` | L3498 | 2 |
| `_select_model_nontty` | `_select_model_nontty()` | L3515 | 2 |
| `_read_menu_key` | `_read_menu_key()` | L3539 | 4 |
| `_render_menu_lines` | `_render_menu_lines()` | L3597 | 2 |
| `select_model_interactive` | `select_model_interactive()` | L3638 | 2 |
| `get_sessions_dir` | `get_sessions_dir()` | L3775 | 18 |
| `get_max_saved_sessions` | `get_max_saved_sessions()` | L3783 | 2 |
| `is_valid_session_id` | `is_valid_session_id()` | L3791 | 10 |
| `atomic_write_file` | `atomic_write_file()` | L3801 | 4 |
| `_read_file_utf8` | `_read_file_utf8()` | L3835 | 6 |
| `_count_user_turns_from_messages` | `_count_user_turns_from_messages()` | L3844 | 2 |
| `_extract_session_index_entry` | `_extract_session_index_entry()` | L3867 | 4 |
| `save_sessions_index` | `save_sessions_index()` | L3886 | 6 |
| `rebuild_sessions_index` | `rebuild_sessions_index()` | L3895 | 2 |
| `load_sessions_index` | `load_sessions_index()` | L3931 | 10 |
| `_prune_old_sessions` | `_prune_old_sessions()` | L3950 | 2 |
| `save_session` | `save_session()` | L3967 | 10 |
| `load_session` | `load_session()` | L4033 | 6 |
| `delete_session` | `delete_session()` | L4049 | 2 |
| `list_sessions` | `list_sessions()` | L4066 | 2 |
| `_resolve_result` | `_resolve_result()` | L4092 | 2 |
| `resolve_session_id` | `resolve_session_id()` | L4104 | 6 |
| `get_current_model` | `get_current_model()` | L4172 | 2 |
| `get_current_provider` | `get_current_provider()` | L4176 | 2 |
| `get_current_api_url` | `get_current_api_url()` | L4180 | 2 |
| `get_auto_mode` | `get_auto_mode()` | L4184 | 2 |
| `set_auto_mode` | `set_auto_mode()` | L4188 | 4 |
| `get_max_tokens` | `get_max_tokens()` | L4194 | 2 |
| `set_max_tokens` | `set_max_tokens()` | L4198 | 2 |
| `_default_session_stats` | `_default_session_stats()` | L4209 | 6 |
| `get_session_stats` | `get_session_stats()` | L4224 | 14 |
| `record_session_api_usage` | `record_session_api_usage()` | L4234 | 4 |
| `record_session_tool_call` | `record_session_tool_call()` | L4253 | 4 |
| `record_session_subagent_call` | `record_session_subagent_call()` | L4266 | 2 |
| `generate_session_id` | `generate_session_id()` | L4276 | 4 |
| `init_session` | `init_session()` | L4295 | 6 |
| `get_current_session` | `get_current_session()` | L4316 | 6 |
| `archive_session` | `archive_session()` | L4321 | 2 |
| `handle_new_command` | `handle_new_command()` | L4329 | 2 |
| `show_help` | `show_help()` | L4343 | 2 |
| `handle_ctx_command` | `handle_ctx_command()` | L4365 | 2 |
| `handle_auto_command` | `handle_auto_command()` | L4390 | 2 |
| `handle_manual_command` | `handle_manual_command()` | L4398 | 2 |
| `handle_models_command` | `handle_models_command()` | L4406 | 2 |
| `handle_stats_command` | `handle_stats_command()` | L4433 | 2 |
| `handle_sysinfo_command` | `handle_sysinfo_command()` | L4448 | 2 |
| `compact_tool_result_content` | `compact_tool_result_content()` | L4463 | 2 |
| `estimate_session_chars` | `estimate_session_chars()` | L4519 | 4 |
| `_find_user_turn_indices` | `_find_user_turn_indices()` | L4545 | 4 |
| `count_user_turns` | `count_user_turns()` | L4571 | 6 |
| `count_assistant_turns` | `count_assistant_turns()` | L4579 | 2 |
| `compact_session_history` | `compact_session_history()` | L4592 | 4 |
| `auto_compact_session_if_needed` | `auto_compact_session_if_needed()` | L4654 | 2 |
| `handle_compact_command` | `handle_compact_command()` | L4679 | 2 |
| `_sanitize_session_title` | `_sanitize_session_title()` | L4706 | 6 |
| `sanitize_session_title` | `sanitize_session_title()` | L4720 | 0 |
| `_generate_fallback_title` | `_generate_fallback_title()` | L4724 | 2 |
| `_extract_first_user_prompt` | `_extract_first_user_prompt()` | L4735 | 2 |
| `_has_assistant_message` | `_has_assistant_message()` | L4754 | 2 |
| `generate_and_set_session_title` | `generate_and_set_session_title()` | L4763 | 4 |
| `generate_session_title` | `generate_session_title()` | L4835 | 0 |
| `switch_to_session` | `switch_to_session()` | L4839 | 4 |
| `delete_session_command` | `delete_session_command()` | L4884 | 2 |
| `handle_session_command` | `handle_session_command()` | L4916 | 2 |
| `_normalize_path` | `_normalize_path()` | L4949 | 2 |
| `get_recent_sessions` | `get_recent_sessions()` | L4956 | 2 |
| `_format_session_menu_row` | `_format_session_menu_row()` | L4990 | 4 |
| `select_session_nontty` | `select_session_nontty()` | L5023 | 2 |
| `_render_session_menu_lines` | `_render_session_menu_lines()` | L5071 | 2 |
| `select_session_interactive` | `select_session_interactive()` | L5140 | 2 |
| `handle_sessions_command` | `handle_sessions_command()` | L5278 | 2 |
| `get_hooks_dir` | `get_hooks_dir()` | L5351 | 2 |
| `hook_script_path` | `hook_script_path()` | L5358 | 2 |
| `hook_warn` | `hook_warn()` | L5364 | 2 |
| `_hook_timeout` | `_hook_timeout()` | L5369 | 2 |
| `_hook_disabled` | `_hook_disabled()` | L5374 | 2 |
| `_hook_stat_problem` | `_hook_stat_problem()` | L5381 | 2 |
| `_hook_unsafe_reason` | `_hook_unsafe_reason()` | L5388 | 2 |
| `hook_path_is_safe` | `hook_path_is_safe()` | L5402 | 2 |
| `_hook_build_payload` | `_hook_build_payload()` | L5409 | 2 |
| `_hook_env` | `_hook_env()` | L5428 | 2 |
| `_hook_write_file` | `_hook_write_file()` | L5442 | 2 |
| `_hook_slurp` | `_hook_slurp()` | L5450 | 2 |
| `_hook_exec_child` | `_hook_exec_child()` | L5466 | 2 |
| `_hook_wait` | `_hook_wait()` | L5477 | 2 |
| `_hook_collect` | `_hook_collect()` | L5490 | 2 |
| `_hook_spawn_and_wait` | `_hook_spawn_and_wait()` | L5501 | 2 |
| `_hook_run_process` | `_hook_run_process()` | L5515 | 2 |
| `_hook_new_result` | `_hook_new_result()` | L5525 | 6 |
| `_hook_add_warning` | `_hook_add_warning()` | L5534 | 8 |
| `_hook_error_result` | `_hook_error_result()` | L5539 | 4 |
| `_hook_clean_context` | `_hook_clean_context()` | L5548 | 2 |
| `_hook_trim` | `_hook_trim()` | L5557 | 4 |
| `_hook_apply_block` | `_hook_apply_block()` | L5566 | 2 |
| `_hook_apply_fields` | `_hook_apply_fields()` | L5590 | 2 |
| `_hook_parse_stdout` | `_hook_parse_stdout()` | L5602 | 2 |
| `_hook_parse_result` | `_hook_parse_result()` | L5610 | 2 |
| `_hook_skipped` | `_hook_skipped()` | L5632 | 2 |
| `_hook_execute` | `_hook_execute()` | L5640 | 2 |
| `run_hook` | `run_hook()` | L5650 | 10 |
| `hook_pre_tool_use` | `hook_pre_tool_use()` | L5664 | 2 |
| `hook_post_tool_use` | `hook_post_tool_use()` | L5674 | 2 |
| `hook_user_prompt_submit` | `hook_user_prompt_submit()` | L5686 | 2 |
| `_hook_in_subagent` | `_hook_in_subagent()` | L5696 | 4 |
| `hook_session_start` | `hook_session_start()` | L5700 | 8 |
| `hook_session_end` | `hook_session_end()` | L5710 | 8 |
| `_ensure_parent_dir` | `_ensure_parent_dir()` | L5721 | 2 |
| `_slice_file_lines` | `_slice_file_lines()` | L5733 | 2 |
| `_tool_read_file` | `_tool_read_file()` | L5744 | 0 |
| `_tool_write_file` | `_tool_write_file()` | L5759 | 0 |
| `_count_substring_occurrences` | `_count_substring_occurrences()` | L5776 | 2 |
| `_find_target_in_raw` | `_find_target_in_raw()` | L5787 | 2 |
| `_replace_non_overlapping` | `_replace_non_overlapping()` | L5799 | 2 |
| `_edit_file_by_target` | `_edit_file_by_target()` | L5808 | 2 |
| `_expected_line_slice` | `_expected_line_slice()` | L5835 | 2 |
| `_compute_relocated_range` | `_compute_relocated_range()` | L5843 | 2 |
| `_relocate_target_lines` | `_relocate_target_lines()` | L5853 | 2 |
| `_validate_edit_line_bounds` | `_validate_edit_line_bounds()` | L5876 | 2 |
| `_apply_line_edit` | `_apply_line_edit()` | L5885 | 2 |
| `_edit_file_by_range` | `_edit_file_by_range()` | L5902 | 2 |
| `_read_utf8_lines` | `_read_utf8_lines()` | L5922 | 2 |
| `_first_defined_param` | `_first_defined_param()` | L5930 | 2 |
| `_validate_target_edit_params` | `_validate_target_edit_params()` | L5938 | 2 |
| `_tool_edit_file` | `_tool_edit_file()` | L5946 | 0 |
| `_tool_list_dir` | `_tool_list_dir()` | L5979 | 0 |
| `_grep_scan_file` | `_grep_scan_file()` | L5997 | 2 |
| `_tool_grep` | `_tool_grep()` | L6023 | 0 |
| `_tool_glob` | `_tool_glob()` | L6103 | 0 |
| `_shell_hires_time` | `_shell_hires_time()` | L6156 | 4 |
| `_kill_process_tree` | `_kill_process_tree()` | L6160 | 4 |
| `_truncate_output` | `_truncate_output()` | L6172 | 4 |
| `_slurp_temp_output` | `_slurp_temp_output()` | L6188 | 2 |
| `_execute_shell_fallback` | `_execute_shell_fallback()` | L6206 | 2 |
| `_should_show_shell_timer` | `_should_show_shell_timer()` | L6230 | 2 |
| `_clear_shell_timer` | `_clear_shell_timer()` | L6237 | 2 |
| `_update_shell_timer` | `_update_shell_timer()` | L6243 | 2 |
| `_wait_forked_child` | `_wait_forked_child()` | L6251 | 4 |
| `_execute_shell_command` | `_execute_shell_command()` | L6287 | 2 |
| `_tool_run_shell` | `_tool_run_shell()` | L6319 | 0 |
| `_tool_fetch_url` | `_tool_fetch_url()` | L6339 | 0 |
| `_parse_positive_int` | `_parse_positive_int()` | L6438 | 2 |
| `doom_loop_thresholds` | `doom_loop_thresholds()` | L6447 | 2 |
| `doom_loop_init` | `doom_loop_init()` | L6454 | 4 |
| `doom_loop_signature` | `doom_loop_signature()` | L6467 | 2 |
| `doom_loop_record` | `doom_loop_record()` | L6474 | 4 |
| `doom_loop_warning_note` | `doom_loop_warning_note()` | L6492 | 4 |
| `doom_loop_block_message` | `doom_loop_block_message()` | L6500 | 4 |
| `doom_loop_skip_message` | `doom_loop_skip_message()` | L6506 | 4 |
| `confirm` | `confirm()` | L6654 | 8 |
| `confirm_tool` | `confirm_tool()` | L6663 | 14 |
| `get_subagent_tools` | `get_subagent_tools()` | L6677 | 2 |
| `format_tool_result` | `format_tool_result()` | L6706 | 6 |
| `_tool_invoke_subagent` | `_tool_invoke_subagent()` | L6719 | 0 |
| `_tool_mcp_read_resource` | `_tool_mcp_read_resource()` | L6727 | 0 |
| `run_tool` | `run_tool()` | L6745 | 4 |
| `_dispatch_tool` | `_dispatch_tool()` | L6761 | 2 |
| `_normalize_subagent_type` | `_normalize_subagent_type()` | L6776 | 2 |
| `_resolve_subagent_model` | `_resolve_subagent_model()` | L6781 | 2 |
| `_extract_subagent_turn_blocks` | `_extract_subagent_turn_blocks()` | L6794 | 2 |
| `_build_subagent_continuation_prompt` | `_build_subagent_continuation_prompt()` | L6809 | 2 |
| `_execute_subagent_tool_call` | `_execute_subagent_tool_call()` | L6816 | 2 |
| `_subagent_tree_notice` | `_subagent_tree_notice()` | L6828 | 2 |
| `_run_subagent_tool_calls` | `_run_subagent_tool_calls()` | L6835 | 2 |
| `_finish_subagent_with_status` | `_finish_subagent_with_status()` | L6878 | 4 |
| `_handle_subagent_error` | `_handle_subagent_error()` | L6885 | 2 |
| `_fetch_subagent_turn` | `_fetch_subagent_turn()` | L6891 | 2 |
| `_finalize_subagent_text` | `_finalize_subagent_text()` | L6913 | 2 |
| `_format_subagent_max_turns_summary` | `_format_subagent_max_turns_summary()` | L6919 | 2 |
| `_can_continue_subagent` | `_can_continue_subagent()` | L6925 | 2 |
| `_inject_subagent_turn_warning` | `_inject_subagent_turn_warning()` | L6933 | 2 |
| `run_subagent` | `run_subagent()` | L6941 | 2 |
| `get_mcp_config_path` | `get_mcp_config_path()` | L7048 | 4 |
| `_normalize_mcp_headers` | `_normalize_mcp_headers()` | L7069 | 2 |
| `_trim_mcp_scalar` | `_trim_mcp_scalar()` | L7090 | 6 |
| `_parse_stdio_server_entry` | `_parse_stdio_server_entry()` | L7099 | 2 |
| `_parse_mcp_server_entry` | `_parse_mcp_server_entry()` | L7128 | 2 |
| `parse_mcp_config` | `parse_mcp_config()` | L7164 | 2 |
| `mcp_read_file` | `mcp_read_file()` | L7190 | 2 |
| `load_mcp_config` | `load_mcp_config()` | L7207 | 4 |
| `_serialize_mcp_server_entry` | `_serialize_mcp_server_entry()` | L7259 | 2 |
| `save_mcp_config` | `save_mcp_config()` | L7286 | 4 |
| `_mcp_client_info` | `_mcp_client_info()` | L7330 | 4 |
| `mcp_build_meta` | `mcp_build_meta()` | L7338 | 4 |
| `_mcp_should_attach_meta` | `_mcp_should_attach_meta()` | L7351 | 2 |
| `mcp_build_request` | `mcp_build_request()` | L7364 | 18 |
| `mcp_build_notification` | `mcp_build_notification()` | L7387 | 2 |
| `mcp_build_discover_request` | `mcp_build_discover_request()` | L7400 | 2 |
| `mcp_build_init_request` | `mcp_build_init_request()` | L7410 | 2 |
| `mcp_build_init_notification` | `mcp_build_init_notification()` | L7426 | 2 |
| `mcp_build_tools_list_request` | `mcp_build_tools_list_request()` | L7431 | 0 |
| `mcp_build_tools_call_request` | `mcp_build_tools_call_request()` | L7438 | 2 |
| `mcp_build_tasks_get_request` | `mcp_build_tasks_get_request()` | L7447 | 2 |
| `mcp_build_tasks_cancel_request` | `mcp_build_tasks_cancel_request()` | L7454 | 2 |
| `mcp_build_tasks_update_request` | `mcp_build_tasks_update_request()` | L7461 | 2 |
| `mcp_build_skills_list_request` | `mcp_build_skills_list_request()` | L7470 | 0 |
| `mcp_build_resources_read_request` | `mcp_build_resources_read_request()` | L7477 | 2 |
| `_mcp_extract_sse_data` | `_mcp_extract_sse_data()` | L7484 | 4 |
| `mcp_parse_response` | `mcp_parse_response()` | L7501 | 0 |
| `mcp_normalize_tool_schema` | `mcp_normalize_tool_schema()` | L7540 | 2 |
| `mcp_normalize_tool` | `mcp_normalize_tool()` | L7565 | 2 |
| `_mcp_get_curl` | `_mcp_get_curl()` | L7595 | 2 |
| `_mcp_get_cacert` | `_mcp_get_cacert()` | L7604 | 2 |
| `_mcp_quote` | `_mcp_quote()` | L7613 | 0 |
| `_mcp_protocol_version` | `_mcp_protocol_version()` | L7620 | 2 |
| `_mcp_prepare_headers` | `_mcp_prepare_headers()` | L7629 | 2 |
| `_mcp_write_curl_config` | `_mcp_write_curl_config()` | L7656 | 2 |
| `_mcp_extract_session_id` | `_mcp_extract_session_id()` | L7680 | 2 |
| `_mcp_format_result` | `_mcp_format_result()` | L7699 | 2 |
| `mcp_http_post` | `mcp_http_post()` | L7770 | 2 |
| `_mcp_is_stdio_server` | `_mcp_is_stdio_server()` | L7924 | 10 |
| `mcp_transport_send` | `mcp_transport_send()` | L7936 | 14 |
| `_mcp_stdio_resolve_server` | `_mcp_stdio_resolve_server()` | L7951 | 8 |
| `_mcp_stdio_close_handle` | `_mcp_stdio_close_handle()` | L7960 | 4 |
| `_mcp_stdio_reap_pid` | `_mcp_stdio_reap_pid()` | L7968 | 2 |
| `mcp_stdio_close` | `mcp_stdio_close()` | L7992 | 8 |
| `_mcp_stdio_exec_child` | `_mcp_stdio_exec_child()` | L8010 | 2 |
| `_mcp_stdio_close_fhs` | `_mcp_stdio_close_fhs()` | L8051 | 2 |
| `mcp_stdio_spawn` | `mcp_stdio_spawn()` | L8057 | 2 |
| `_mcp_stdio_now` | `_mcp_stdio_now()` | L8106 | 2 |
| `_mcp_stdio_make_error` | `_mcp_stdio_make_error()` | L8110 | 6 |
| `_mcp_stdio_return_error` | `_mcp_stdio_return_error()` | L8119 | 2 |
| `_mcp_stdio_encode_payload` | `_mcp_stdio_encode_payload()` | L8126 | 4 |
| `_mcp_stdio_write_line` | `_mcp_stdio_write_line()` | L8144 | 4 |
| `_mcp_stdio_drain_stderr` | `_mcp_stdio_drain_stderr()` | L8167 | 4 |
| `_mcp_stdio_drain_available_stderr` | `_mcp_stdio_drain_available_stderr()` | L8185 | 4 |
| `_mcp_stdio_stderr_suffix` | `_mcp_stdio_stderr_suffix()` | L8202 | 6 |
| `_mcp_stdio_extract_line` | `_mcp_stdio_extract_line()` | L8215 | 2 |
| `_mcp_stdio_handle_server_request` | `_mcp_stdio_handle_server_request()` | L8227 | 2 |
| `_mcp_stdio_process_buffered_lines` | `_mcp_stdio_process_buffered_lines()` | L8252 | 2 |
| `_mcp_stdio_poll_once` | `_mcp_stdio_poll_once()` | L8271 | 2 |
| `_mcp_stdio_wait_response` | `_mcp_stdio_wait_response()` | L8306 | 2 |
| `mcp_stdio_send` | `mcp_stdio_send()` | L8334 | 2 |
| `mcp_unregister_server_tools` | `mcp_unregister_server_tools()` | L8394 | 4 |
| `mcp_unregister_server_skills` | `mcp_unregister_server_skills()` | L8423 | 4 |
| `mcp_disconnect_server` | `mcp_disconnect_server()` | L8435 | 6 |
| `mcp_disconnect_all` | `mcp_disconnect_all()` | L8451 | 2 |
| `_mcp_fetch_paginated` | `_mcp_fetch_paginated()` | L8459 | 4 |
| `_mcp_fetch_server_tools` | `_mcp_fetch_server_tools()` | L8489 | 2 |
| `_mcp_cap_enabled` | `_mcp_cap_enabled()` | L8494 | 2 |
| `_mcp_server_supports_skills` | `_mcp_server_supports_skills()` | L8502 | 2 |
| `_mcp_fetch_server_skills` | `_mcp_fetch_server_skills()` | L8522 | 2 |
| `_mcp_extract_error_msg` | `_mcp_extract_error_msg()` | L8527 | 14 |
| `_mcp_apply_handshake_metadata` | `_mcp_apply_handshake_metadata()` | L8536 | 4 |
| `_mcp_is_discover_unsupported` | `_mcp_is_discover_unsupported()` | L8554 | 2 |
| `_mcp_handshake_1x` | `_mcp_handshake_1x()` | L8572 | 2 |
| `_mcp_handshake` | `_mcp_handshake()` | L8590 | 2 |
| `mcp_connect_server` | `mcp_connect_server()` | L8616 | 6 |
| `_mcp_format_content_item` | `_mcp_format_content_item()` | L8693 | 2 |
| `mcp_format_call_result` | `mcp_format_call_result()` | L8720 | 6 |
| `_mcp_poll_interval_sec` | `_mcp_poll_interval_sec()` | L8754 | 2 |
| `_mcp_format_task_terminal` | `_mcp_format_task_terminal()` | L8764 | 2 |
| `_mcp_coerce_elicit_value` | `_mcp_coerce_elicit_value()` | L8787 | 2 |
| `_mcp_prompt_form_field` | `_mcp_prompt_form_field()` | L8813 | 2 |
| `_mcp_elicit_form` | `_mcp_elicit_form()` | L8844 | 2 |
| `_mcp_elicit_url` | `_mcp_elicit_url()` | L8864 | 2 |
| `mcp_handle_elicitation` | `mcp_handle_elicitation()` | L8879 | 4 |
| `_mcp_cancel_task` | `_mcp_cancel_task()` | L8902 | 2 |
| `_mcp_poll_task` | `_mcp_poll_task()` | L8910 | 2 |
| `mcp_execute_tool` | `mcp_execute_tool()` | L8968 | 2 |
| `_mcp_format_resource_result` | `_mcp_format_resource_result()` | L9011 | 2 |
| `mcp_read_resource` | `mcp_read_resource()` | L9035 | 2 |
| `mcp_init_all` | `mcp_init_all()` | L9070 | 2 |
| `_mcp_cmd_help` | `_mcp_cmd_help()` | L9088 | 2 |
| `_mcp_format_server_proto` | `_mcp_format_server_proto()` | L9102 | 2 |
| `_mcp_format_named_count` | `_mcp_format_named_count()` | L9112 | 2 |
| `_mcp_format_server_target` | `_mcp_format_server_target()` | L9121 | 2 |
| `_mcp_cmd_list` | `_mcp_cmd_list()` | L9135 | 2 |
| `_mcp_tokenize_args` | `_mcp_tokenize_args()` | L9164 | 2 |
| `_mcp_parse_http_headers` | `_mcp_parse_http_headers()` | L9199 | 2 |
| `_mcp_parse_stdio_add_tokens` | `_mcp_parse_stdio_add_tokens()` | L9218 | 2 |
| `_mcp_print_add_usage` | `_mcp_print_add_usage()` | L9267 | 2 |
| `_mcp_cmd_add` | `_mcp_cmd_add()` | L9273 | 2 |
| `_mcp_cmd_remove` | `_mcp_cmd_remove()` | L9336 | 2 |
| `_mcp_cmd_refresh` | `_mcp_cmd_refresh()` | L9359 | 2 |
| `_mcp_cmd_skills` | `_mcp_cmd_skills()` | L9379 | 2 |
| `handle_mcp_command` | `handle_mcp_command()` | L9401 | 2 |
| `_has_hires_time` | `_has_hires_time()` | L9439 | 2 |
| `_hires_time` | `_hires_time()` | L9440 | 4 |
| `_debug_log` | `_debug_log()` | L9448 | 16 |
| `_utf8_char_len` | `_utf8_char_len()` | L9471 | 8 |
| `_char_width` | `_char_width()` | L9482 | 8 |
| `_display_width_chars` | `_display_width_chars()` | L9495 | 4 |
| `_display_width` | `_display_width()` | L9504 | 0 |
| `_consume_term_resized` | `_consume_term_resized()` | L9517 | 4 |
| `_term_size` | `_term_size()` | L9530 | 8 |
| `_is_cached_term_valid` | `_is_cached_term_valid()` | L9552 | 2 |
| `_read_cpr_number` | `_read_cpr_number()` | L9556 | 2 |
| `_query_cursor_pos` | `_query_cursor_pos()` | L9580 | 4 |
| `_query_cursor_row` | `_query_cursor_row()` | L9620 | 4 |
| `_probe_terminal_size` | `_probe_terminal_size()` | L9636 | 2 |
| `_is_legacy_darwin` | `_is_legacy_darwin()` | L9668 | 4 |
| `_should_probe_terminal_size` | `_should_probe_terminal_size()` | L9680 | 2 |
| `_resolve_terminal_geometry` | `_resolve_terminal_geometry()` | L9689 | 2 |
| `_advance_cell` | `_advance_cell()` | L9719 | 4 |
| `_walk_cells` | `_walk_cells()` | L9727 | 4 |
| `_walk_position` | `_walk_position()` | L9735 | 6 |
| `_wrap_editor_text` | `_wrap_editor_text()` | L9746 | 2 |
| `_cursor_positions` | `_cursor_positions()` | L9773 | 2 |
| `_move_cursor_vertical` | `_move_cursor_vertical()` | L9794 | 2 |
| `_decode_kitty_u` | `_decode_kitty_u()` | L9827 | 2 |
| `_decode_csi_key` | `_decode_csi_key()` | L9839 | 2 |
| `_can_use_extended_keys` | `_can_use_extended_keys()` | L9851 | 4 |
| `_enable_extended_keys` | `_enable_extended_keys()` | L9860 | 2 |
| `_disable_extended_keys` | `_disable_extended_keys()` | L9867 | 2 |
| `_utf8_prev_pos` | `_utf8_prev_pos()` | L9883 | 4 |
| `_editor_headroom` | `_editor_headroom()` | L9891 | 2 |
| `_editor_redraw` | `_editor_redraw()` | L9913 | 14 |
| `_editor_finish_line` | `_editor_finish_line()` | L9941 | 4 |
| `_editor_handle_resize` | `_editor_handle_resize()` | L9949 | 2 |
| `_editor_read_raw_byte` | `_editor_read_raw_byte()` | L9957 | 2 |
| `_editor_read_byte` | `_editor_read_byte()` | L9976 | 10 |
| `_editor_read_csi` | `_editor_read_csi()` | L9990 | 2 |
| `_editor_move_vertical` | `_editor_move_vertical()` | L10008 | 2 |
| `_act_submit` | `_act_submit()` | L10034 | 0 |
| `_act_ctrl_c` | `_act_ctrl_c()` | L10040 | 0 |
| `_act_ctrl_d` | `_act_ctrl_d()` | L10046 | 0 |
| `_act_newline` | `_act_newline()` | L10053 | 0 |
| `_act_backspace` | `_act_backspace()` | L10061 | 0 |
| `_act_delete` | `_act_delete()` | L10071 | 0 |
| `_act_esc` | `_act_esc()` | L10079 | 0 |
| `_editor_apply_action` | `_editor_apply_action()` | L10107 | 6 |
| `_editor_move_horizontal` | `_editor_move_horizontal()` | L10113 | 2 |
| `_editor_handle_csi` | `_editor_handle_csi()` | L10124 | 2 |
| `_editor_handle_escape` | `_editor_handle_escape()` | L10138 | 2 |
| `_editor_try_fast_append` | `_editor_try_fast_append()` | L10148 | 2 |
| `_editor_insert_char` | `_editor_insert_char()` | L10160 | 2 |
| `_editor_print_prompt` | `_editor_print_prompt()` | L10178 | 2 |
| `_editor_init_state` | `_editor_init_state()` | L10189 | 2 |
| `_editor_dispatch_byte` | `_editor_dispatch_byte()` | L10207 | 2 |
| `_editor_run_loop` | `_editor_run_loop()` | L10222 | 2 |
| `read_line_interactive` | `read_line_interactive()` | L10240 | 10 |
| `read_secret_or_cancel` | `read_secret_or_cancel()` | L10278 | 4 |
| `read_line_or_cancel` | `read_line_or_cancel()` | L10285 | 2 |
| `_read_prompt_or_cancel` | `_read_prompt_or_cancel()` | L10290 | 4 |
| `_visible_width` | `_visible_width()` | L10332 | 8 |
| `_get_markdown_term_cols` | `_get_markdown_term_cols()` | L10341 | 2 |
| `_sum_widths` | `_sum_widths()` | L10355 | 2 |
| `_lock_narrow_columns` | `_lock_narrow_columns()` | L10362 | 2 |
| `_balance_col_remainder` | `_balance_col_remainder()` | L10382 | 2 |
| `_distribute_wide_columns` | `_distribute_wide_columns()` | L10411 | 2 |
| `_allocate_table_col_widths` | `_allocate_table_col_widths()` | L10426 | 2 |
| `_update_active_sgr` | `_update_active_sgr()` | L10442 | 2 |
| `_break_long_token` | `_break_long_token()` | L10452 | 2 |
| `_wrap_words_raw` | `_wrap_words_raw()` | L10481 | 2 |
| `_wrap_table_cell` | `_wrap_table_cell()` | L10520 | 4 |
| `_split_table_row` | `_split_table_row()` | L10538 | 2 |
| `_parse_table_alignment` | `_parse_table_alignment()` | L10546 | 2 |
| `_align_cell` | `_align_cell()` | L10565 | 4 |
| `_format_table_row_cells` | `_format_table_row_cells()` | L10582 | 2 |
| `_render_wrapped_grid_row` | `_render_wrapped_grid_row()` | L10598 | 2 |
| `_collect_table_metrics` | `_collect_table_metrics()` | L10620 | 2 |
| `_resolve_card_headers` | `_resolve_card_headers()` | L10637 | 2 |
| `_render_markdown_table_cards` | `_render_markdown_table_cards()` | L10649 | 2 |
| `_max_row_cols` | `_max_row_cols()` | L10679 | 2 |
| `_assemble_grid_table` | `_assemble_grid_table()` | L10688 | 2 |
| `_render_markdown_table` | `_render_markdown_table()` | L10703 | 2 |
| `_md_color` | `_md_color()` | L10726 | 18 |
| `_format_link_span` | `_format_link_span()` | L10731 | 2 |
| `format_inline_markdown` | `format_inline_markdown()` | L10739 | 10 |
| `_format_header_line` | `_format_header_line()` | L10776 | 2 |
| `_format_blockquote_line` | `_format_blockquote_line()` | L10795 | 2 |
| `_format_list_line` | `_format_list_line()` | L10806 | 2 |
| `_format_block_line` | `_format_block_line()` | L10831 | 2 |
| `_format_code_block_line` | `_format_code_block_line()` | L10860 | 0 |
| `_format_code_fence_header` | `_format_code_fence_header()` | L10867 | 2 |
| `_flush_markdown_table_buf` | `_flush_markdown_table_buf()` | L10875 | 2 |
| `render_markdown` | `render_markdown()` | L10882 | 4 |
| `_init_standalone_markdown_colors` | `_init_standalone_markdown_colors()` | L10916 | 0 |
| `extract_basename` | `extract_basename()` | L10959 | 6 |
| `truncate_text` | `truncate_text()` | L10970 | 14 |
| `_format_line_range` | `_format_line_range()` | L10985 | 4 |
| `_summary_file_base` | `_summary_file_base()` | L11000 | 6 |
| `_summary_read_file` | `_summary_read_file()` | L11006 | 0 |
| `_summary_write_file` | `_summary_write_file()` | L11012 | 0 |
| `_summary_edit_file` | `_summary_edit_file()` | L11020 | 0 |
| `_summary_run_shell` | `_summary_run_shell()` | L11033 | 0 |
| `_summary_list_dir` | `_summary_list_dir()` | L11039 | 0 |
| `_summary_pattern_and_path` | `_summary_pattern_and_path()` | L11045 | 4 |
| `_summary_grep` | `_summary_grep()` | L11055 | 0 |
| `_summary_glob` | `_summary_glob()` | L11056 | 0 |
| `_format_subagent_tag` | `_format_subagent_tag()` | L11058 | 4 |
| `_summary_invoke_subagent` | `_summary_invoke_subagent()` | L11063 | 0 |
| `_summary_fetch_url` | `_summary_fetch_url()` | L11073 | 0 |
| `_summary_generic_tool` | `_summary_generic_tool()` | L11079 | 0 |
| `format_tool_summary` | `format_tool_summary()` | L11103 | 4 |
| `format_tool_call` | `format_tool_call()` | L11113 | 2 |
| `tool_call_gap` | `tool_call_gap()` | L11123 | 2 |
| `_format_dim_status` | `_format_dim_status()` | L11128 | 6 |
| `format_thinking_status` | `format_thinking_status()` | L11137 | 4 |
| `format_running_status` | `format_running_status()` | L11143 | 2 |
| `finalize_thinking_line` | `finalize_thinking_line()` | L11149 | 2 |
| `clear_thinking_line` | `clear_thinking_line()` | L11154 | 10 |
| `_can_show_startup_status` | `_can_show_startup_status()` | L11161 | 6 |
| `_format_startup_status_line` | `_format_startup_status_line()` | L11169 | 4 |
| `startup_status_step` | `startup_status_step()` | L11176 | 4 |
| `startup_status_update_last` | `startup_status_update_last()` | L11185 | 2 |
| `startup_status_clear` | `startup_status_clear()` | L11194 | 2 |
| `format_retry_status` | `format_retry_status()` | L11206 | 2 |
| `_format_dim_line` | `_format_dim_line()` | L11211 | 4 |
| `format_doom_loop_warning` | `format_doom_loop_warning()` | L11220 | 4 |
| `format_doom_loop_stop` | `format_doom_loop_stop()` | L11230 | 4 |
| `format_subagent_start` | `format_subagent_start()` | L11239 | 2 |
| `format_subagent_tool_call` | `format_subagent_tool_call()` | L11249 | 2 |
| `format_subagent_finish` | `format_subagent_finish()` | L11258 | 4 |
| `slow_print` | `slow_print()` | L11268 | 2 |
| `show_banner` | `show_banner()` | L11295 | 2 |
| `format_duration` | `format_duration()` | L11366 | 2 |
| `format_number_comma` | `format_number_comma()` | L11388 | 8 |
| `_format_stats_header` | `_format_stats_header()` | L11401 | 2 |
| `_format_stats_activity` | `_format_stats_activity()` | L11428 | 2 |
| `_format_stats_tokens` | `_format_stats_tokens()` | L11448 | 2 |
| `_format_stats_tools` | `_format_stats_tools()` | L11473 | 2 |
| `_format_stats_compaction` | `_format_stats_compaction()` | L11495 | 2 |
| `format_session_stats` | `format_session_stats()` | L11510 | 2 |
| `_extract_message_text_preview` | `_extract_message_text_preview()` | L11528 | 2 |
| `_find_recent_session_exchanges` | `_find_recent_session_exchanges()` | L11555 | 2 |
| `format_session_resume_summary` | `format_session_resume_summary()` | L11598 | 4 |
| `_decode_cli_utf8` | `_decode_cli_utf8()` | L11649 | 2 |
| `_consume_cli_value` | `_consume_cli_value()` | L11657 | 2 |
| `parse_cli_args` | `parse_cli_args()` | L11667 | 2 |
| `_activate_resumed_session` | `_activate_resumed_session()` | L11698 | 2 |
| `_find_latest_cwd_session_id` | `_find_latest_cwd_session_id()` | L11710 | 2 |
| `init_startup_session` | `init_startup_session()` | L11719 | 2 |
| `run_prompt_mode` | `run_prompt_mode()` | L11759 | 2 |
| `handle_openai_switch` | `handle_openai_switch()` | L11778 | 2 |
| `init_application` | `init_application()` | L11863 | 2 |
| `complete_interrupted_tool_results` | `complete_interrupted_tool_results()` | L11943 | 6 |
| `_handle_request_interrupt` | `_handle_request_interrupt()` | L11967 | 2 |
| `_execute_response_blocks` | `_execute_response_blocks()` | L11981 | 2 |
| `run_request_loop` | `run_request_loop()` | L12029 | 2 |
| `execute_user_turn` | `execute_user_turn()` | L12091 | 2 |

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

## [`src/doom_loop.pl`](../src/doom_loop.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_parse_positive_int` | `_parse_positive_int()` | L3 | 2 |
| `doom_loop_thresholds` | `doom_loop_thresholds()` | L12 | 2 |
| `doom_loop_init` | `doom_loop_init()` | L19 | 4 |
| `doom_loop_signature` | `doom_loop_signature()` | L32 | 2 |
| `doom_loop_record` | `doom_loop_record()` | L39 | 4 |
| `doom_loop_warning_note` | `doom_loop_warning_note()` | L57 | 4 |
| `doom_loop_block_message` | `doom_loop_block_message()` | L65 | 4 |
| `doom_loop_skip_message` | `doom_loop_skip_message()` | L71 | 4 |

## [`src/header.pl`](../src/header.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `env_lookup` | `env_lookup()` | L39 | 68 |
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
| `cursor_hide` | `cursor_hide()` | L256 | 8 |
| `cursor_show` | `cursor_show()` | L262 | 16 |
| `configure_provider` | `configure_provider()` | L329 | 6 |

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
| `is_interrupt_watch_active` | `is_interrupt_watch_active()` | L52 | 4 |
| `is_interrupted` | `is_interrupted()` | L56 | 0 |
| `trigger_interrupt` | `trigger_interrupt()` | L60 | 2 |
| `_read_watch_byte` | `_read_watch_byte()` | L65 | 6 |
| `_consume_escape_sequence` | `_consume_escape_sequence()` | L79 | 2 |
| `_handle_esc_byte` | `_handle_esc_byte()` | L96 | 2 |
| `check_interrupt` | `check_interrupt()` | L112 | 12 |
| `die_if_interrupted` | `die_if_interrupted()` | L134 | 20 |
| `is_interrupt_error` | `is_interrupt_error()` | L139 | 10 |
| `interruptible_sleep` | `interruptible_sleep()` | L145 | 6 |

## [`src/json.pl`](../src/json.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `encode` | `encode()` | L7 | 51 |
| `encode_string` | `encode_string()` | L36 | 2 |
| `decode` | `decode()` | L48 | 57 |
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
| `complete_interrupted_tool_results` | `complete_interrupted_tool_results()` | L168 | 6 |
| `_handle_request_interrupt` | `_handle_request_interrupt()` | L192 | 2 |
| `_execute_response_blocks` | `_execute_response_blocks()` | L206 | 2 |
| `run_request_loop` | `run_request_loop()` | L254 | 2 |
| `execute_user_turn` | `execute_user_turn()` | L316 | 2 |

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
| `_mcp_cancel_task` | `_mcp_cancel_task()` | L213 | 2 |
| `_mcp_poll_task` | `_mcp_poll_task()` | L221 | 2 |
| `mcp_execute_tool` | `mcp_execute_tool()` | L279 | 2 |
| `_mcp_format_resource_result` | `_mcp_format_resource_result()` | L322 | 2 |
| `mcp_read_resource` | `mcp_read_resource()` | L346 | 2 |
| `mcp_init_all` | `mcp_init_all()` | L381 | 2 |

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
| `_tool_boundaries_rules` | `_tool_boundaries_rules()` | L75 | 0 |
| `_main_intro` | `_main_intro()` | L118 | 4 |
| `_plan_intro` | `_plan_intro()` | L134 | 4 |
| `_build_intro` | `_build_intro()` | L150 | 4 |
| `_compose_prompt_rules` | `_compose_prompt_rules()` | L165 | 4 |
| `get_subagent_base_prompt` | `get_subagent_base_prompt()` | L183 | 0 |
| `_resolve_prompt_system_info` | `_resolve_prompt_system_info()` | L189 | 2 |
| `_resolve_prompt_os_cpu` | `_resolve_prompt_os_cpu()` | L201 | 4 |
| `_resolve_prompt_env_rules` | `_resolve_prompt_env_rules()` | L213 | 4 |
| `_append_project_context` | `_append_project_context()` | L221 | 4 |
| `build_system_prompt` | `build_system_prompt()` | L234 | 2 |
| `build_subagent_prompt` | `build_subagent_prompt()` | L242 | 2 |
| `get_subagent_system_prompt` | `get_subagent_system_prompt()` | L254 | 2 |
| `get_subagent_initial_prompt` | `get_subagent_initial_prompt()` | L262 | 2 |
| `get_subagent_countdown_note` | `get_subagent_countdown_note()` | L268 | 4 |
| `get_subagent_graceful_exit_warning` | `get_subagent_graceful_exit_warning()` | L273 | 2 |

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
| `_gemini_content_part` | `_gemini_content_part()` | L90 | 2 |
| `_gemini_message_parts` | `_gemini_message_parts()` | L135 | 2 |
| `build_request_gemini` | `build_request_gemini()` | L148 | 2 |
| `_clean_gemini_schema` | `_clean_gemini_schema()` | L172 | 0 |
| `_gemini_thinking_config` | `_gemini_thinking_config()` | L284 | 2 |
| `_schema_fix_booleans` | `_schema_fix_booleans()` | L300 | 2 |
| `build_request_openai` | `build_request_openai()` | L322 | 2 |

## [`src/providers_response.pl`](../src/providers_response.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_merge_consecutive_blocks` | `_merge_consecutive_blocks()` | L1 | 2 |
| `parse_response` | `parse_response()` | L22 | 6 |
| `_decode_openai_tool_args` | `_decode_openai_tool_args()` | L37 | 2 |
| `parse_response_openai` | `parse_response_openai()` | L53 | 2 |
| `parse_response_anthropic` | `parse_response_anthropic()` | L84 | 2 |
| `_extract_thought_signature` | `_extract_thought_signature()` | L94 | 2 |
| `_append_gemini_text_block` | `_append_gemini_text_block()` | L104 | 2 |
| `parse_response_gemini` | `parse_response_gemini()` | L117 | 2 |
| `has_thinking_block` | `has_thinking_block()` | L155 | 4 |
| `is_response_truncated` | `is_response_truncated()` | L164 | 2 |
| `extract_api_usage_anthropic` | `extract_api_usage_anthropic()` | L189 | 2 |
| `extract_api_usage_gemini` | `extract_api_usage_gemini()` | L201 | 2 |
| `extract_api_usage_openai` | `extract_api_usage_openai()` | L219 | 2 |
| `extract_api_usage` | `extract_api_usage()` | L236 | 2 |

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
| `_subagent_tree_notice` | `_subagent_tree_notice()` | L55 | 2 |
| `_run_subagent_tool_calls` | `_run_subagent_tool_calls()` | L62 | 2 |
| `_finish_subagent_with_status` | `_finish_subagent_with_status()` | L105 | 4 |
| `_handle_subagent_error` | `_handle_subagent_error()` | L112 | 2 |
| `_fetch_subagent_turn` | `_fetch_subagent_turn()` | L118 | 2 |
| `_finalize_subagent_text` | `_finalize_subagent_text()` | L140 | 2 |
| `_format_subagent_max_turns_summary` | `_format_subagent_max_turns_summary()` | L146 | 2 |
| `_can_continue_subagent` | `_can_continue_subagent()` | L152 | 2 |
| `_inject_subagent_turn_warning` | `_inject_subagent_turn_warning()` | L160 | 2 |
| `run_subagent` | `run_subagent()` | L168 | 2 |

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

## [`src/term_status.pl`](../src/term_status.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `term_status_set_headless` | `term_status_set_headless()` | L13 | 2 |
| `term_status_set_output` | `term_status_set_output()` | L19 | 0 |
| `term_status_state` | `term_status_state()` | L25 | 4 |
| `term_status_enabled` | `term_status_enabled()` | L29 | 4 |
| `_sanitize_osc_7501_msg` | `_sanitize_osc_7501_msg()` | L42 | 2 |
| `format_osc_7501` | `format_osc_7501()` | L56 | 2 |
| `term_status_set` | `term_status_set()` | L70 | 14 |
| `_term_status_msg_opts` | `_term_status_msg_opts()` | L85 | 10 |
| `term_status_idle` | `term_status_idle()` | L89 | 4 |
| `term_status_working` | `term_status_working()` | L94 | 2 |
| `term_status_blocked` | `term_status_blocked()` | L99 | 2 |
| `term_status_done` | `term_status_done()` | L105 | 2 |
| `term_status_error` | `term_status_error()` | L110 | 2 |
| `term_status_clear` | `term_status_clear()` | L115 | 6 |
| `term_status_with_blocked` | `term_status_with_blocked()` | L119 | 6 |

## [`src/terminal.pl`](../src/terminal.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_utf8_prev_pos` | `_utf8_prev_pos()` | L8 | 4 |
| `_editor_headroom` | `_editor_headroom()` | L16 | 2 |
| `_editor_redraw` | `_editor_redraw()` | L38 | 14 |
| `_editor_finish_line` | `_editor_finish_line()` | L66 | 4 |
| `_editor_handle_resize` | `_editor_handle_resize()` | L74 | 2 |
| `_editor_read_raw_byte` | `_editor_read_raw_byte()` | L82 | 2 |
| `_editor_read_byte` | `_editor_read_byte()` | L101 | 10 |
| `_editor_read_csi` | `_editor_read_csi()` | L115 | 2 |
| `_editor_move_vertical` | `_editor_move_vertical()` | L133 | 2 |
| `_act_submit` | `_act_submit()` | L159 | 0 |
| `_act_ctrl_c` | `_act_ctrl_c()` | L165 | 0 |
| `_act_ctrl_d` | `_act_ctrl_d()` | L171 | 0 |
| `_act_newline` | `_act_newline()` | L178 | 0 |
| `_act_backspace` | `_act_backspace()` | L186 | 0 |
| `_act_delete` | `_act_delete()` | L196 | 0 |
| `_act_esc` | `_act_esc()` | L204 | 0 |
| `_editor_apply_action` | `_editor_apply_action()` | L232 | 6 |
| `_editor_move_horizontal` | `_editor_move_horizontal()` | L238 | 2 |
| `_editor_handle_csi` | `_editor_handle_csi()` | L249 | 2 |
| `_editor_handle_escape` | `_editor_handle_escape()` | L263 | 2 |
| `_editor_try_fast_append` | `_editor_try_fast_append()` | L273 | 2 |
| `_editor_insert_char` | `_editor_insert_char()` | L285 | 2 |
| `_editor_print_prompt` | `_editor_print_prompt()` | L303 | 2 |
| `_editor_init_state` | `_editor_init_state()` | L314 | 2 |
| `_editor_dispatch_byte` | `_editor_dispatch_byte()` | L332 | 2 |
| `_editor_run_loop` | `_editor_run_loop()` | L347 | 2 |
| `read_line_interactive` | `read_line_interactive()` | L365 | 10 |
| `read_secret_or_cancel` | `read_secret_or_cancel()` | L403 | 4 |
| `read_line_or_cancel` | `read_line_or_cancel()` | L410 | 2 |
| `_read_prompt_or_cancel` | `_read_prompt_or_cancel()` | L415 | 4 |

## [`src/terminal_geometry.pl`](../src/terminal_geometry.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_has_hires_time` | `_has_hires_time()` | L8 | 2 |
| `_hires_time` | `_hires_time()` | L9 | 4 |
| `_debug_log` | `_debug_log()` | L17 | 16 |
| `_utf8_char_len` | `_utf8_char_len()` | L40 | 8 |
| `_char_width` | `_char_width()` | L51 | 8 |
| `_display_width_chars` | `_display_width_chars()` | L64 | 4 |
| `_display_width` | `_display_width()` | L73 | 0 |
| `_consume_term_resized` | `_consume_term_resized()` | L86 | 4 |
| `_term_size` | `_term_size()` | L99 | 8 |
| `_is_cached_term_valid` | `_is_cached_term_valid()` | L121 | 2 |
| `_read_cpr_number` | `_read_cpr_number()` | L125 | 2 |
| `_query_cursor_pos` | `_query_cursor_pos()` | L149 | 4 |
| `_query_cursor_row` | `_query_cursor_row()` | L189 | 4 |
| `_probe_terminal_size` | `_probe_terminal_size()` | L205 | 2 |
| `_is_legacy_darwin` | `_is_legacy_darwin()` | L237 | 4 |
| `_should_probe_terminal_size` | `_should_probe_terminal_size()` | L249 | 2 |
| `_resolve_terminal_geometry` | `_resolve_terminal_geometry()` | L258 | 2 |
| `_advance_cell` | `_advance_cell()` | L288 | 4 |
| `_walk_cells` | `_walk_cells()` | L296 | 4 |
| `_walk_position` | `_walk_position()` | L304 | 6 |
| `_wrap_editor_text` | `_wrap_editor_text()` | L315 | 2 |
| `_cursor_positions` | `_cursor_positions()` | L342 | 2 |
| `_move_cursor_vertical` | `_move_cursor_vertical()` | L363 | 2 |
| `_decode_kitty_u` | `_decode_kitty_u()` | L396 | 2 |
| `_decode_csi_key` | `_decode_csi_key()` | L408 | 2 |
| `_can_use_extended_keys` | `_can_use_extended_keys()` | L420 | 4 |
| `_enable_extended_keys` | `_enable_extended_keys()` | L429 | 2 |
| `_disable_extended_keys` | `_disable_extended_keys()` | L436 | 2 |

## [`src/tool_params.pl`](../src/tool_params.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_first_nonempty_param` | `_first_nonempty_param()` | L2 | 14 |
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
| `confirm` | `confirm()` | L141 | 8 |
| `confirm_tool` | `confirm_tool()` | L150 | 14 |
| `get_subagent_tools` | `get_subagent_tools()` | L164 | 2 |
| `format_tool_result` | `format_tool_result()` | L193 | 6 |
| `_tool_invoke_subagent` | `_tool_invoke_subagent()` | L206 | 0 |
| `_tool_mcp_read_resource` | `_tool_mcp_read_resource()` | L214 | 0 |
| `run_tool` | `run_tool()` | L232 | 4 |
| `_dispatch_tool` | `_dispatch_tool()` | L248 | 2 |

## [`src/tools_exec.pl`](../src/tools_exec.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_shell_hires_time` | `_shell_hires_time()` | L3 | 4 |
| `_kill_process_tree` | `_kill_process_tree()` | L7 | 4 |
| `_truncate_output` | `_truncate_output()` | L19 | 4 |
| `_slurp_temp_output` | `_slurp_temp_output()` | L35 | 2 |
| `_execute_shell_fallback` | `_execute_shell_fallback()` | L53 | 2 |
| `_should_show_shell_timer` | `_should_show_shell_timer()` | L77 | 2 |
| `_clear_shell_timer` | `_clear_shell_timer()` | L84 | 2 |
| `_update_shell_timer` | `_update_shell_timer()` | L90 | 2 |
| `_wait_forked_child` | `_wait_forked_child()` | L98 | 4 |
| `_execute_shell_command` | `_execute_shell_command()` | L134 | 2 |
| `_tool_run_shell` | `_tool_run_shell()` | L166 | 0 |
| `_tool_fetch_url` | `_tool_fetch_url()` | L186 | 0 |

## [`src/tools_file.pl`](../src/tools_file.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_ensure_parent_dir` | `_ensure_parent_dir()` | L2 | 2 |
| `_slice_file_lines` | `_slice_file_lines()` | L14 | 2 |
| `_tool_read_file` | `_tool_read_file()` | L25 | 0 |
| `_tool_write_file` | `_tool_write_file()` | L40 | 0 |
| `_count_substring_occurrences` | `_count_substring_occurrences()` | L57 | 2 |
| `_find_target_in_raw` | `_find_target_in_raw()` | L68 | 2 |
| `_replace_non_overlapping` | `_replace_non_overlapping()` | L80 | 2 |
| `_edit_file_by_target` | `_edit_file_by_target()` | L89 | 2 |
| `_expected_line_slice` | `_expected_line_slice()` | L116 | 2 |
| `_compute_relocated_range` | `_compute_relocated_range()` | L124 | 2 |
| `_relocate_target_lines` | `_relocate_target_lines()` | L134 | 2 |
| `_validate_edit_line_bounds` | `_validate_edit_line_bounds()` | L157 | 2 |
| `_apply_line_edit` | `_apply_line_edit()` | L166 | 2 |
| `_edit_file_by_range` | `_edit_file_by_range()` | L183 | 2 |
| `_read_utf8_lines` | `_read_utf8_lines()` | L203 | 2 |
| `_first_defined_param` | `_first_defined_param()` | L211 | 2 |
| `_validate_target_edit_params` | `_validate_target_edit_params()` | L219 | 2 |
| `_tool_edit_file` | `_tool_edit_file()` | L227 | 0 |
| `_tool_list_dir` | `_tool_list_dir()` | L260 | 0 |
| `_grep_scan_file` | `_grep_scan_file()` | L278 | 2 |
| `_tool_grep` | `_tool_grep()` | L304 | 0 |
| `_tool_glob` | `_tool_glob()` | L384 | 0 |

## [`src/transport.pl`](../src/transport.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_is_tty_active` | `_is_tty_active()` | L3 | 10 |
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
| `_summary_run_shell` | `_summary_run_shell()` | L77 | 0 |
| `_summary_list_dir` | `_summary_list_dir()` | L83 | 0 |
| `_summary_pattern_and_path` | `_summary_pattern_and_path()` | L89 | 4 |
| `_summary_grep` | `_summary_grep()` | L99 | 0 |
| `_summary_glob` | `_summary_glob()` | L100 | 0 |
| `_format_subagent_tag` | `_format_subagent_tag()` | L102 | 4 |
| `_summary_invoke_subagent` | `_summary_invoke_subagent()` | L107 | 0 |
| `_summary_fetch_url` | `_summary_fetch_url()` | L117 | 0 |
| `_summary_generic_tool` | `_summary_generic_tool()` | L123 | 0 |
| `format_tool_summary` | `format_tool_summary()` | L147 | 4 |
| `format_tool_call` | `format_tool_call()` | L157 | 2 |
| `tool_call_gap` | `tool_call_gap()` | L167 | 2 |
| `_format_dim_status` | `_format_dim_status()` | L172 | 6 |
| `format_thinking_status` | `format_thinking_status()` | L181 | 4 |
| `format_running_status` | `format_running_status()` | L187 | 2 |
| `finalize_thinking_line` | `finalize_thinking_line()` | L193 | 2 |
| `clear_thinking_line` | `clear_thinking_line()` | L198 | 10 |
| `_can_show_startup_status` | `_can_show_startup_status()` | L205 | 6 |
| `_format_startup_status_line` | `_format_startup_status_line()` | L213 | 4 |
| `startup_status_step` | `startup_status_step()` | L220 | 4 |
| `startup_status_update_last` | `startup_status_update_last()` | L229 | 2 |
| `startup_status_clear` | `startup_status_clear()` | L238 | 2 |
| `format_retry_status` | `format_retry_status()` | L250 | 2 |
| `_format_dim_line` | `_format_dim_line()` | L255 | 4 |
| `format_doom_loop_warning` | `format_doom_loop_warning()` | L264 | 4 |
| `format_doom_loop_stop` | `format_doom_loop_stop()` | L274 | 4 |
| `format_subagent_start` | `format_subagent_start()` | L283 | 2 |
| `format_subagent_tool_call` | `format_subagent_tool_call()` | L293 | 2 |
| `format_subagent_finish` | `format_subagent_finish()` | L302 | 4 |
| `slow_print` | `slow_print()` | L312 | 2 |
| `show_banner` | `show_banner()` | L339 | 2 |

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
