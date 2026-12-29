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
| `_task_completion_rules` | `_task_completion_rules()` | L1321 | 0 |
| `_tool_boundaries_rules` | `_tool_boundaries_rules()` | L1386 | 0 |
| `_security_rules` | `_security_rules()` | L1418 | 0 |
| `_main_intro` | `_main_intro()` | L1439 | 4 |
| `_plan_intro` | `_plan_intro()` | L1456 | 4 |
| `_build_intro` | `_build_intro()` | L1469 | 4 |
| `_compose_prompt_rules` | `_compose_prompt_rules()` | L1483 | 4 |
| `get_subagent_base_prompt` | `get_subagent_base_prompt()` | L1504 | 0 |
| `_resolve_prompt_system_info` | `_resolve_prompt_system_info()` | L1510 | 2 |
| `_resolve_prompt_os_cpu` | `_resolve_prompt_os_cpu()` | L1522 | 4 |
| `_resolve_prompt_env_rules` | `_resolve_prompt_env_rules()` | L1534 | 4 |
| `_append_project_context` | `_append_project_context()` | L1542 | 4 |
| `build_system_prompt` | `build_system_prompt()` | L1555 | 2 |
| `build_subagent_prompt` | `build_subagent_prompt()` | L1563 | 2 |
| `get_subagent_system_prompt` | `get_subagent_system_prompt()` | L1575 | 2 |
| `get_subagent_initial_prompt` | `get_subagent_initial_prompt()` | L1583 | 2 |
| `get_subagent_countdown_note` | `get_subagent_countdown_note()` | L1589 | 4 |
| `get_subagent_graceful_exit_warning` | `get_subagent_graceful_exit_warning()` | L1594 | 2 |
| `read_agents_file` | `read_agents_file()` | L1613 | 2 |
| `_resolve_context_dirs` | `_resolve_context_dirs()` | L1626 | 4 |
| `_is_same_inode` | `_is_same_inode()` | L1635 | 4 |
| `get_agents_context` | `get_agents_context()` | L1646 | 2 |
| `_clean_yaml_scalar` | `_clean_yaml_scalar()` | L1672 | 2 |
| `_parse_frontmatter_block` | `_parse_frontmatter_block()` | L1684 | 2 |
| `_first_body_summary_line` | `_first_body_summary_line()` | L1709 | 2 |
| `parse_skill_frontmatter` | `parse_skill_frontmatter()` | L1721 | 2 |
| `_scan_skills_dir` | `_scan_skills_dir()` | L1751 | 2 |
| `discover_skills` | `discover_skills()` | L1772 | 2 |
| `_sanitize_skill_field` | `_sanitize_skill_field()` | L1785 | 2 |
| `get_skills_context` | `get_skills_context()` | L1794 | 2 |
| `get_current_datetime_string` | `get_current_datetime_string()` | L1831 | 0 |
| `get_current_date_string` | `get_current_date_string()` | L1843 | 2 |
| `get_effective_system_prompt` | `get_effective_system_prompt()` | L1854 | 6 |
| `_interrupt_now` | `_interrupt_now()` | L1910 | 4 |
| `begin_interrupt_watch` | `begin_interrupt_watch()` | L1914 | 2 |
| `end_interrupt_watch` | `end_interrupt_watch()` | L1937 | 4 |
| `is_interrupt_watch_active` | `is_interrupt_watch_active()` | L1949 | 4 |
| `is_interrupted` | `is_interrupted()` | L1953 | 0 |
| `trigger_interrupt` | `trigger_interrupt()` | L1957 | 2 |
| `_read_watch_byte` | `_read_watch_byte()` | L1962 | 6 |
| `_consume_escape_sequence` | `_consume_escape_sequence()` | L1976 | 2 |
| `_handle_esc_byte` | `_handle_esc_byte()` | L1993 | 2 |
| `check_interrupt` | `check_interrupt()` | L2009 | 12 |
| `die_if_interrupted` | `die_if_interrupted()` | L2031 | 20 |
| `is_interrupt_error` | `is_interrupt_error()` | L2036 | 10 |
| `interruptible_sleep` | `interruptible_sleep()` | L2042 | 6 |
| `encode` | `encode()` | L2073 | 51 |
| `encode_string` | `encode_string()` | L2102 | 2 |
| `decode` | `decode()` | L2114 | 57 |
| `_skip_ws` | `_skip_ws()` | L2122 | 6 |
| `_decode_value` | `_decode_value()` | L2128 | 6 |
| `_decode_object` | `_decode_object()` | L2164 | 2 |
| `_decode_array` | `_decode_array()` | L2189 | 2 |
| `_decode_string` | `_decode_string()` | L2210 | 4 |
| `_is_tty_active` | `_is_tty_active()` | L2290 | 10 |
| `_has_request_body` | `_has_request_body()` | L2295 | 4 |
| `_read_and_unlink` | `_read_and_unlink()` | L2301 | 6 |
| `_create_secure_tempfile` | `_create_secure_tempfile()` | L2317 | 8 |
| `_write_curl_config` | `_write_curl_config()` | L2335 | 2 |
| `_build_curl_cmd` | `_build_curl_cmd()` | L2364 | 4 |
| `_run_curl_sync` | `_run_curl_sync()` | L2369 | 2 |
| `_exec_curl_child` | `_exec_curl_child()` | L2376 | 2 |
| `_wait_curl_timer` | `_wait_curl_timer()` | L2388 | 2 |
| `_execute_curl` | `_execute_curl()` | L2410 | 2 |
| `_decode_api_response` | `_decode_api_response()` | L2442 | 2 |
| `_is_retryable_error` | `_is_retryable_error()` | L2463 | 2 |
| `_call_api_once` | `_call_api_once()` | L2474 | 2 |
| `call_api` | `call_api()` | L2522 | 12 |
| `quote` | `quote()` | L2555 | 4 |
| `build_headers` | `build_headers()` | L2569 | 6 |
| `build_request` | `build_request()` | L2583 | 6 |
| `_merge_consecutive_anthropic_messages` | `_merge_consecutive_anthropic_messages()` | L2592 | 2 |
| `build_request_anthropic` | `build_request_anthropic()` | L2619 | 2 |
| `_gemini_content_part` | `_gemini_content_part()` | L2652 | 2 |
| `_gemini_message_parts` | `_gemini_message_parts()` | L2697 | 2 |
| `build_request_gemini` | `build_request_gemini()` | L2710 | 2 |
| `_clean_gemini_schema` | `_clean_gemini_schema()` | L2734 | 0 |
| `_gemini_thinking_config` | `_gemini_thinking_config()` | L2846 | 2 |
| `_schema_fix_booleans` | `_schema_fix_booleans()` | L2862 | 2 |
| `build_request_openai` | `build_request_openai()` | L2884 | 2 |
| `_merge_consecutive_blocks` | `_merge_consecutive_blocks()` | L2953 | 2 |
| `parse_response` | `parse_response()` | L2974 | 6 |
| `_decode_openai_tool_args` | `_decode_openai_tool_args()` | L2989 | 2 |
| `parse_response_openai` | `parse_response_openai()` | L3005 | 2 |
| `parse_response_anthropic` | `parse_response_anthropic()` | L3036 | 2 |
| `_extract_thought_signature` | `_extract_thought_signature()` | L3046 | 2 |
| `_append_gemini_text_block` | `_append_gemini_text_block()` | L3056 | 2 |
| `parse_response_gemini` | `parse_response_gemini()` | L3069 | 2 |
| `has_thinking_block` | `has_thinking_block()` | L3107 | 4 |
| `is_response_truncated` | `is_response_truncated()` | L3116 | 2 |
| `extract_api_usage_anthropic` | `extract_api_usage_anthropic()` | L3141 | 2 |
| `extract_api_usage_gemini` | `extract_api_usage_gemini()` | L3153 | 2 |
| `extract_api_usage_openai` | `extract_api_usage_openai()` | L3171 | 2 |
| `extract_api_usage` | `extract_api_usage()` | L3188 | 2 |
| `fetch_models` | `fetch_models()` | L3211 | 2 |
| `_fetch_models_anthropic` | `_fetch_models_anthropic()` | L3243 | 2 |
| `_fetch_models_gemini` | `_fetch_models_gemini()` | L3275 | 2 |
| `_fetch_models_openai` | `_fetch_models_openai()` | L3318 | 2 |
| `gemini_key_setup` | `gemini_key_setup()` | L3366 | 2 |
| `_validate_gemini_key` | `_validate_gemini_key()` | L3453 | 0 |
| `_maybe_save_gemini_key` | `_maybe_save_gemini_key()` | L3489 | 0 |
| `_normalize_models` | `_normalize_models()` | L3532 | 2 |
| `_select_model_nontty` | `_select_model_nontty()` | L3549 | 2 |
| `_read_menu_key` | `_read_menu_key()` | L3573 | 4 |
| `_render_menu_lines` | `_render_menu_lines()` | L3631 | 2 |
| `select_model_interactive` | `select_model_interactive()` | L3672 | 2 |
| `get_sessions_dir` | `get_sessions_dir()` | L3809 | 18 |
| `get_max_saved_sessions` | `get_max_saved_sessions()` | L3817 | 2 |
| `is_valid_session_id` | `is_valid_session_id()` | L3825 | 10 |
| `atomic_write_file` | `atomic_write_file()` | L3835 | 4 |
| `_read_file_utf8` | `_read_file_utf8()` | L3869 | 6 |
| `_count_user_turns_from_messages` | `_count_user_turns_from_messages()` | L3878 | 2 |
| `_extract_session_index_entry` | `_extract_session_index_entry()` | L3901 | 4 |
| `save_sessions_index` | `save_sessions_index()` | L3920 | 6 |
| `rebuild_sessions_index` | `rebuild_sessions_index()` | L3929 | 2 |
| `load_sessions_index` | `load_sessions_index()` | L3965 | 10 |
| `_prune_old_sessions` | `_prune_old_sessions()` | L3984 | 2 |
| `save_session` | `save_session()` | L4001 | 10 |
| `load_session` | `load_session()` | L4067 | 6 |
| `delete_session` | `delete_session()` | L4083 | 2 |
| `list_sessions` | `list_sessions()` | L4100 | 2 |
| `_resolve_result` | `_resolve_result()` | L4126 | 2 |
| `resolve_session_id` | `resolve_session_id()` | L4138 | 6 |
| `get_current_model` | `get_current_model()` | L4206 | 2 |
| `get_current_provider` | `get_current_provider()` | L4210 | 2 |
| `get_current_api_url` | `get_current_api_url()` | L4214 | 2 |
| `get_auto_mode` | `get_auto_mode()` | L4218 | 2 |
| `set_auto_mode` | `set_auto_mode()` | L4222 | 4 |
| `get_max_tokens` | `get_max_tokens()` | L4228 | 2 |
| `set_max_tokens` | `set_max_tokens()` | L4232 | 2 |
| `_default_session_stats` | `_default_session_stats()` | L4243 | 6 |
| `get_session_stats` | `get_session_stats()` | L4258 | 14 |
| `record_session_api_usage` | `record_session_api_usage()` | L4268 | 4 |
| `record_session_tool_call` | `record_session_tool_call()` | L4287 | 4 |
| `record_session_subagent_call` | `record_session_subagent_call()` | L4300 | 2 |
| `generate_session_id` | `generate_session_id()` | L4310 | 4 |
| `init_session` | `init_session()` | L4329 | 6 |
| `get_current_session` | `get_current_session()` | L4350 | 6 |
| `archive_session` | `archive_session()` | L4355 | 2 |
| `handle_new_command` | `handle_new_command()` | L4363 | 2 |
| `show_help` | `show_help()` | L4377 | 2 |
| `handle_ctx_command` | `handle_ctx_command()` | L4399 | 2 |
| `handle_auto_command` | `handle_auto_command()` | L4424 | 2 |
| `handle_manual_command` | `handle_manual_command()` | L4432 | 2 |
| `handle_models_command` | `handle_models_command()` | L4440 | 2 |
| `handle_stats_command` | `handle_stats_command()` | L4467 | 2 |
| `handle_sysinfo_command` | `handle_sysinfo_command()` | L4482 | 2 |
| `_session_scratch_base_dir` | `_session_scratch_base_dir()` | L4492 | 2 |
| `get_session_scratch_dir` | `get_session_scratch_dir()` | L4497 | 2 |
| `compact_tool_result_content` | `compact_tool_result_content()` | L4511 | 2 |
| `estimate_session_chars` | `estimate_session_chars()` | L4567 | 4 |
| `_find_user_turn_indices` | `_find_user_turn_indices()` | L4593 | 4 |
| `count_user_turns` | `count_user_turns()` | L4619 | 6 |
| `count_assistant_turns` | `count_assistant_turns()` | L4627 | 2 |
| `compact_session_history` | `compact_session_history()` | L4640 | 4 |
| `auto_compact_session_if_needed` | `auto_compact_session_if_needed()` | L4702 | 2 |
| `handle_compact_command` | `handle_compact_command()` | L4727 | 2 |
| `_sanitize_session_title` | `_sanitize_session_title()` | L4754 | 6 |
| `sanitize_session_title` | `sanitize_session_title()` | L4768 | 0 |
| `_generate_fallback_title` | `_generate_fallback_title()` | L4772 | 2 |
| `_extract_first_user_prompt` | `_extract_first_user_prompt()` | L4783 | 2 |
| `_has_assistant_message` | `_has_assistant_message()` | L4802 | 2 |
| `generate_and_set_session_title` | `generate_and_set_session_title()` | L4811 | 4 |
| `generate_session_title` | `generate_session_title()` | L4883 | 0 |
| `switch_to_session` | `switch_to_session()` | L4887 | 4 |
| `delete_session_command` | `delete_session_command()` | L4932 | 2 |
| `handle_session_command` | `handle_session_command()` | L4964 | 2 |
| `_normalize_path` | `_normalize_path()` | L4997 | 2 |
| `get_recent_sessions` | `get_recent_sessions()` | L5004 | 2 |
| `_format_session_menu_row` | `_format_session_menu_row()` | L5038 | 4 |
| `select_session_nontty` | `select_session_nontty()` | L5071 | 2 |
| `_render_session_menu_lines` | `_render_session_menu_lines()` | L5119 | 2 |
| `select_session_interactive` | `select_session_interactive()` | L5188 | 2 |
| `handle_sessions_command` | `handle_sessions_command()` | L5326 | 2 |
| `get_hooks_dir` | `get_hooks_dir()` | L5399 | 2 |
| `hook_script_path` | `hook_script_path()` | L5406 | 2 |
| `hook_warn` | `hook_warn()` | L5412 | 2 |
| `_hook_timeout` | `_hook_timeout()` | L5417 | 2 |
| `_hook_disabled` | `_hook_disabled()` | L5422 | 2 |
| `_hook_stat_problem` | `_hook_stat_problem()` | L5429 | 2 |
| `_hook_unsafe_reason` | `_hook_unsafe_reason()` | L5436 | 2 |
| `hook_path_is_safe` | `hook_path_is_safe()` | L5450 | 2 |
| `_hook_build_payload` | `_hook_build_payload()` | L5457 | 2 |
| `_hook_env` | `_hook_env()` | L5476 | 2 |
| `_hook_write_file` | `_hook_write_file()` | L5490 | 2 |
| `_hook_slurp` | `_hook_slurp()` | L5498 | 2 |
| `_hook_exec_child` | `_hook_exec_child()` | L5514 | 2 |
| `_hook_wait` | `_hook_wait()` | L5525 | 2 |
| `_hook_collect` | `_hook_collect()` | L5538 | 2 |
| `_hook_spawn_and_wait` | `_hook_spawn_and_wait()` | L5549 | 2 |
| `_hook_run_process` | `_hook_run_process()` | L5563 | 2 |
| `_hook_new_result` | `_hook_new_result()` | L5573 | 6 |
| `_hook_add_warning` | `_hook_add_warning()` | L5582 | 8 |
| `_hook_error_result` | `_hook_error_result()` | L5587 | 4 |
| `_hook_clean_context` | `_hook_clean_context()` | L5596 | 2 |
| `_hook_trim` | `_hook_trim()` | L5605 | 4 |
| `_hook_apply_block` | `_hook_apply_block()` | L5614 | 2 |
| `_hook_apply_fields` | `_hook_apply_fields()` | L5638 | 2 |
| `_hook_parse_stdout` | `_hook_parse_stdout()` | L5650 | 2 |
| `_hook_parse_result` | `_hook_parse_result()` | L5658 | 2 |
| `_hook_skipped` | `_hook_skipped()` | L5680 | 2 |
| `_hook_execute` | `_hook_execute()` | L5688 | 2 |
| `run_hook` | `run_hook()` | L5698 | 10 |
| `hook_pre_tool_use` | `hook_pre_tool_use()` | L5712 | 2 |
| `hook_post_tool_use` | `hook_post_tool_use()` | L5722 | 2 |
| `hook_user_prompt_submit` | `hook_user_prompt_submit()` | L5734 | 2 |
| `_hook_in_subagent` | `_hook_in_subagent()` | L5744 | 4 |
| `hook_session_start` | `hook_session_start()` | L5748 | 8 |
| `hook_session_end` | `hook_session_end()` | L5758 | 8 |
| `_ensure_parent_dir` | `_ensure_parent_dir()` | L5769 | 2 |
| `_slice_file_lines` | `_slice_file_lines()` | L5781 | 2 |
| `_tool_read_file` | `_tool_read_file()` | L5792 | 0 |
| `_tool_write_file` | `_tool_write_file()` | L5807 | 0 |
| `_count_substring_occurrences` | `_count_substring_occurrences()` | L5824 | 2 |
| `_find_target_in_raw` | `_find_target_in_raw()` | L5835 | 2 |
| `_replace_non_overlapping` | `_replace_non_overlapping()` | L5847 | 2 |
| `_edit_file_by_target` | `_edit_file_by_target()` | L5856 | 2 |
| `_expected_line_slice` | `_expected_line_slice()` | L5883 | 2 |
| `_compute_relocated_range` | `_compute_relocated_range()` | L5891 | 2 |
| `_relocate_target_lines` | `_relocate_target_lines()` | L5901 | 2 |
| `_validate_edit_line_bounds` | `_validate_edit_line_bounds()` | L5924 | 2 |
| `_apply_line_edit` | `_apply_line_edit()` | L5933 | 2 |
| `_edit_file_by_range` | `_edit_file_by_range()` | L5950 | 2 |
| `_read_utf8_lines` | `_read_utf8_lines()` | L5970 | 2 |
| `_first_defined_param` | `_first_defined_param()` | L5978 | 2 |
| `_validate_target_edit_params` | `_validate_target_edit_params()` | L5986 | 2 |
| `_tool_edit_file` | `_tool_edit_file()` | L5994 | 0 |
| `_tool_list_dir` | `_tool_list_dir()` | L6027 | 0 |
| `_grep_scan_file` | `_grep_scan_file()` | L6045 | 2 |
| `_tool_grep` | `_tool_grep()` | L6071 | 0 |
| `_tool_glob` | `_tool_glob()` | L6151 | 0 |
| `_shell_hires_time` | `_shell_hires_time()` | L6204 | 4 |
| `_kill_process_tree` | `_kill_process_tree()` | L6208 | 4 |
| `_truncate_output` | `_truncate_output()` | L6220 | 4 |
| `_slurp_temp_output` | `_slurp_temp_output()` | L6236 | 2 |
| `_execute_shell_fallback` | `_execute_shell_fallback()` | L6254 | 2 |
| `_should_show_shell_timer` | `_should_show_shell_timer()` | L6278 | 2 |
| `_clear_shell_timer` | `_clear_shell_timer()` | L6285 | 2 |
| `_update_shell_timer` | `_update_shell_timer()` | L6291 | 2 |
| `_wait_forked_child` | `_wait_forked_child()` | L6299 | 4 |
| `_execute_shell_command` | `_execute_shell_command()` | L6335 | 2 |
| `_tool_run_shell` | `_tool_run_shell()` | L6367 | 0 |
| `_tool_fetch_url` | `_tool_fetch_url()` | L6387 | 0 |
| `_parse_positive_int` | `_parse_positive_int()` | L6486 | 2 |
| `doom_loop_thresholds` | `doom_loop_thresholds()` | L6495 | 2 |
| `doom_loop_init` | `doom_loop_init()` | L6502 | 4 |
| `doom_loop_signature` | `doom_loop_signature()` | L6515 | 2 |
| `doom_loop_record` | `doom_loop_record()` | L6522 | 4 |
| `doom_loop_warning_note` | `doom_loop_warning_note()` | L6540 | 4 |
| `doom_loop_block_message` | `doom_loop_block_message()` | L6548 | 4 |
| `doom_loop_skip_message` | `doom_loop_skip_message()` | L6554 | 4 |
| `confirm` | `confirm()` | L6702 | 8 |
| `confirm_tool` | `confirm_tool()` | L6711 | 14 |
| `get_subagent_tools` | `get_subagent_tools()` | L6725 | 2 |
| `format_tool_result` | `format_tool_result()` | L6754 | 6 |
| `_tool_invoke_subagent` | `_tool_invoke_subagent()` | L6767 | 0 |
| `_tool_mcp_read_resource` | `_tool_mcp_read_resource()` | L6775 | 0 |
| `run_tool` | `run_tool()` | L6793 | 4 |
| `_dispatch_tool` | `_dispatch_tool()` | L6809 | 2 |
| `_normalize_subagent_type` | `_normalize_subagent_type()` | L6824 | 2 |
| `_resolve_subagent_model` | `_resolve_subagent_model()` | L6829 | 2 |
| `_extract_subagent_turn_blocks` | `_extract_subagent_turn_blocks()` | L6842 | 2 |
| `_build_subagent_continuation_prompt` | `_build_subagent_continuation_prompt()` | L6857 | 2 |
| `_execute_subagent_tool_call` | `_execute_subagent_tool_call()` | L6864 | 2 |
| `_subagent_tree_notice` | `_subagent_tree_notice()` | L6876 | 2 |
| `_run_subagent_tool_calls` | `_run_subagent_tool_calls()` | L6883 | 2 |
| `_finish_subagent_with_status` | `_finish_subagent_with_status()` | L6926 | 4 |
| `_handle_subagent_error` | `_handle_subagent_error()` | L6933 | 2 |
| `_fetch_subagent_turn` | `_fetch_subagent_turn()` | L6939 | 2 |
| `_finalize_subagent_text` | `_finalize_subagent_text()` | L6961 | 2 |
| `_format_subagent_max_turns_summary` | `_format_subagent_max_turns_summary()` | L6967 | 2 |
| `_can_continue_subagent` | `_can_continue_subagent()` | L6973 | 2 |
| `_inject_subagent_turn_warning` | `_inject_subagent_turn_warning()` | L6981 | 2 |
| `run_subagent` | `run_subagent()` | L6989 | 2 |
| `get_mcp_config_path` | `get_mcp_config_path()` | L7096 | 4 |
| `_normalize_mcp_headers` | `_normalize_mcp_headers()` | L7117 | 2 |
| `_trim_mcp_scalar` | `_trim_mcp_scalar()` | L7138 | 6 |
| `_parse_stdio_server_entry` | `_parse_stdio_server_entry()` | L7147 | 2 |
| `_parse_mcp_server_entry` | `_parse_mcp_server_entry()` | L7176 | 2 |
| `parse_mcp_config` | `parse_mcp_config()` | L7212 | 2 |
| `mcp_read_file` | `mcp_read_file()` | L7238 | 2 |
| `load_mcp_config` | `load_mcp_config()` | L7255 | 4 |
| `_serialize_mcp_server_entry` | `_serialize_mcp_server_entry()` | L7307 | 2 |
| `save_mcp_config` | `save_mcp_config()` | L7334 | 4 |
| `_mcp_client_info` | `_mcp_client_info()` | L7378 | 4 |
| `mcp_build_meta` | `mcp_build_meta()` | L7386 | 4 |
| `_mcp_should_attach_meta` | `_mcp_should_attach_meta()` | L7399 | 2 |
| `mcp_build_request` | `mcp_build_request()` | L7412 | 18 |
| `mcp_build_notification` | `mcp_build_notification()` | L7435 | 2 |
| `mcp_build_discover_request` | `mcp_build_discover_request()` | L7448 | 2 |
| `mcp_build_init_request` | `mcp_build_init_request()` | L7458 | 2 |
| `mcp_build_init_notification` | `mcp_build_init_notification()` | L7474 | 2 |
| `mcp_build_tools_list_request` | `mcp_build_tools_list_request()` | L7479 | 0 |
| `mcp_build_tools_call_request` | `mcp_build_tools_call_request()` | L7486 | 2 |
| `mcp_build_tasks_get_request` | `mcp_build_tasks_get_request()` | L7495 | 2 |
| `mcp_build_tasks_cancel_request` | `mcp_build_tasks_cancel_request()` | L7502 | 2 |
| `mcp_build_tasks_update_request` | `mcp_build_tasks_update_request()` | L7509 | 2 |
| `mcp_build_skills_list_request` | `mcp_build_skills_list_request()` | L7518 | 0 |
| `mcp_build_resources_read_request` | `mcp_build_resources_read_request()` | L7525 | 2 |
| `_mcp_extract_sse_data` | `_mcp_extract_sse_data()` | L7532 | 4 |
| `mcp_parse_response` | `mcp_parse_response()` | L7549 | 0 |
| `mcp_normalize_tool_schema` | `mcp_normalize_tool_schema()` | L7588 | 2 |
| `mcp_normalize_tool` | `mcp_normalize_tool()` | L7613 | 2 |
| `_mcp_get_curl` | `_mcp_get_curl()` | L7643 | 2 |
| `_mcp_get_cacert` | `_mcp_get_cacert()` | L7652 | 2 |
| `_mcp_quote` | `_mcp_quote()` | L7661 | 0 |
| `_mcp_protocol_version` | `_mcp_protocol_version()` | L7668 | 2 |
| `_mcp_prepare_headers` | `_mcp_prepare_headers()` | L7677 | 2 |
| `_mcp_write_curl_config` | `_mcp_write_curl_config()` | L7704 | 2 |
| `_mcp_extract_session_id` | `_mcp_extract_session_id()` | L7728 | 2 |
| `_mcp_format_result` | `_mcp_format_result()` | L7747 | 2 |
| `mcp_http_post` | `mcp_http_post()` | L7818 | 2 |
| `_mcp_is_stdio_server` | `_mcp_is_stdio_server()` | L7972 | 10 |
| `mcp_transport_send` | `mcp_transport_send()` | L7984 | 14 |
| `_mcp_stdio_resolve_server` | `_mcp_stdio_resolve_server()` | L7999 | 8 |
| `_mcp_stdio_close_handle` | `_mcp_stdio_close_handle()` | L8008 | 4 |
| `_mcp_stdio_reap_pid` | `_mcp_stdio_reap_pid()` | L8016 | 2 |
| `mcp_stdio_close` | `mcp_stdio_close()` | L8040 | 8 |
| `_mcp_stdio_exec_child` | `_mcp_stdio_exec_child()` | L8058 | 2 |
| `_mcp_stdio_close_fhs` | `_mcp_stdio_close_fhs()` | L8099 | 2 |
| `mcp_stdio_spawn` | `mcp_stdio_spawn()` | L8105 | 2 |
| `_mcp_stdio_now` | `_mcp_stdio_now()` | L8154 | 2 |
| `_mcp_stdio_make_error` | `_mcp_stdio_make_error()` | L8158 | 6 |
| `_mcp_stdio_return_error` | `_mcp_stdio_return_error()` | L8167 | 2 |
| `_mcp_stdio_encode_payload` | `_mcp_stdio_encode_payload()` | L8174 | 4 |
| `_mcp_stdio_write_line` | `_mcp_stdio_write_line()` | L8192 | 4 |
| `_mcp_stdio_drain_stderr` | `_mcp_stdio_drain_stderr()` | L8215 | 4 |
| `_mcp_stdio_drain_available_stderr` | `_mcp_stdio_drain_available_stderr()` | L8233 | 4 |
| `_mcp_stdio_stderr_suffix` | `_mcp_stdio_stderr_suffix()` | L8250 | 6 |
| `_mcp_stdio_extract_line` | `_mcp_stdio_extract_line()` | L8263 | 2 |
| `_mcp_stdio_handle_server_request` | `_mcp_stdio_handle_server_request()` | L8275 | 2 |
| `_mcp_stdio_process_buffered_lines` | `_mcp_stdio_process_buffered_lines()` | L8300 | 2 |
| `_mcp_stdio_poll_once` | `_mcp_stdio_poll_once()` | L8319 | 2 |
| `_mcp_stdio_wait_response` | `_mcp_stdio_wait_response()` | L8354 | 2 |
| `mcp_stdio_send` | `mcp_stdio_send()` | L8382 | 2 |
| `mcp_unregister_server_tools` | `mcp_unregister_server_tools()` | L8442 | 4 |
| `mcp_unregister_server_skills` | `mcp_unregister_server_skills()` | L8471 | 4 |
| `mcp_disconnect_server` | `mcp_disconnect_server()` | L8483 | 6 |
| `mcp_disconnect_all` | `mcp_disconnect_all()` | L8499 | 2 |
| `_mcp_fetch_paginated` | `_mcp_fetch_paginated()` | L8507 | 4 |
| `_mcp_fetch_server_tools` | `_mcp_fetch_server_tools()` | L8537 | 2 |
| `_mcp_cap_enabled` | `_mcp_cap_enabled()` | L8542 | 2 |
| `_mcp_server_supports_skills` | `_mcp_server_supports_skills()` | L8550 | 2 |
| `_mcp_fetch_server_skills` | `_mcp_fetch_server_skills()` | L8570 | 2 |
| `_mcp_extract_error_msg` | `_mcp_extract_error_msg()` | L8575 | 14 |
| `_mcp_apply_handshake_metadata` | `_mcp_apply_handshake_metadata()` | L8584 | 4 |
| `_mcp_is_discover_unsupported` | `_mcp_is_discover_unsupported()` | L8602 | 2 |
| `_mcp_handshake_1x` | `_mcp_handshake_1x()` | L8620 | 2 |
| `_mcp_handshake` | `_mcp_handshake()` | L8638 | 2 |
| `mcp_connect_server` | `mcp_connect_server()` | L8664 | 6 |
| `_mcp_format_content_item` | `_mcp_format_content_item()` | L8741 | 2 |
| `mcp_format_call_result` | `mcp_format_call_result()` | L8768 | 6 |
| `_mcp_poll_interval_sec` | `_mcp_poll_interval_sec()` | L8802 | 2 |
| `_mcp_format_task_terminal` | `_mcp_format_task_terminal()` | L8812 | 2 |
| `_mcp_coerce_elicit_value` | `_mcp_coerce_elicit_value()` | L8835 | 2 |
| `_mcp_prompt_form_field` | `_mcp_prompt_form_field()` | L8861 | 2 |
| `_mcp_elicit_form` | `_mcp_elicit_form()` | L8892 | 2 |
| `_mcp_elicit_url` | `_mcp_elicit_url()` | L8912 | 2 |
| `mcp_handle_elicitation` | `mcp_handle_elicitation()` | L8927 | 4 |
| `_mcp_cancel_task` | `_mcp_cancel_task()` | L8950 | 2 |
| `_mcp_poll_task` | `_mcp_poll_task()` | L8958 | 2 |
| `mcp_execute_tool` | `mcp_execute_tool()` | L9016 | 2 |
| `_mcp_format_resource_result` | `_mcp_format_resource_result()` | L9059 | 2 |
| `mcp_read_resource` | `mcp_read_resource()` | L9083 | 2 |
| `mcp_init_all` | `mcp_init_all()` | L9118 | 2 |
| `_mcp_cmd_help` | `_mcp_cmd_help()` | L9136 | 2 |
| `_mcp_format_server_proto` | `_mcp_format_server_proto()` | L9150 | 2 |
| `_mcp_format_named_count` | `_mcp_format_named_count()` | L9160 | 2 |
| `_mcp_format_server_target` | `_mcp_format_server_target()` | L9169 | 2 |
| `_mcp_cmd_list` | `_mcp_cmd_list()` | L9183 | 2 |
| `_mcp_tokenize_args` | `_mcp_tokenize_args()` | L9212 | 2 |
| `_mcp_parse_http_headers` | `_mcp_parse_http_headers()` | L9247 | 2 |
| `_mcp_parse_stdio_add_tokens` | `_mcp_parse_stdio_add_tokens()` | L9266 | 2 |
| `_mcp_print_add_usage` | `_mcp_print_add_usage()` | L9315 | 2 |
| `_mcp_cmd_add` | `_mcp_cmd_add()` | L9321 | 2 |
| `_mcp_cmd_remove` | `_mcp_cmd_remove()` | L9384 | 2 |
| `_mcp_cmd_refresh` | `_mcp_cmd_refresh()` | L9407 | 2 |
| `_mcp_cmd_skills` | `_mcp_cmd_skills()` | L9427 | 2 |
| `handle_mcp_command` | `handle_mcp_command()` | L9449 | 2 |
| `_has_hires_time` | `_has_hires_time()` | L9487 | 2 |
| `_hires_time` | `_hires_time()` | L9488 | 4 |
| `_debug_log` | `_debug_log()` | L9496 | 16 |
| `_utf8_char_len` | `_utf8_char_len()` | L9519 | 8 |
| `_char_width` | `_char_width()` | L9530 | 8 |
| `_display_width_chars` | `_display_width_chars()` | L9543 | 4 |
| `_display_width` | `_display_width()` | L9552 | 0 |
| `_consume_term_resized` | `_consume_term_resized()` | L9565 | 4 |
| `_term_size` | `_term_size()` | L9578 | 8 |
| `_is_cached_term_valid` | `_is_cached_term_valid()` | L9600 | 2 |
| `_read_cpr_number` | `_read_cpr_number()` | L9604 | 2 |
| `_query_cursor_pos` | `_query_cursor_pos()` | L9628 | 4 |
| `_query_cursor_row` | `_query_cursor_row()` | L9668 | 4 |
| `_probe_terminal_size` | `_probe_terminal_size()` | L9684 | 2 |
| `_is_legacy_darwin` | `_is_legacy_darwin()` | L9716 | 4 |
| `_should_probe_terminal_size` | `_should_probe_terminal_size()` | L9728 | 2 |
| `_resolve_terminal_geometry` | `_resolve_terminal_geometry()` | L9737 | 2 |
| `_advance_cell` | `_advance_cell()` | L9767 | 4 |
| `_walk_cells` | `_walk_cells()` | L9775 | 4 |
| `_walk_position` | `_walk_position()` | L9783 | 6 |
| `_wrap_editor_text` | `_wrap_editor_text()` | L9794 | 2 |
| `_cursor_positions` | `_cursor_positions()` | L9821 | 2 |
| `_move_cursor_vertical` | `_move_cursor_vertical()` | L9842 | 2 |
| `_decode_kitty_u` | `_decode_kitty_u()` | L9875 | 2 |
| `_decode_csi_key` | `_decode_csi_key()` | L9887 | 2 |
| `_can_use_extended_keys` | `_can_use_extended_keys()` | L9899 | 4 |
| `_enable_extended_keys` | `_enable_extended_keys()` | L9908 | 2 |
| `_disable_extended_keys` | `_disable_extended_keys()` | L9915 | 2 |
| `_utf8_prev_pos` | `_utf8_prev_pos()` | L9931 | 4 |
| `_editor_headroom` | `_editor_headroom()` | L9939 | 2 |
| `_editor_redraw` | `_editor_redraw()` | L9961 | 14 |
| `_editor_finish_line` | `_editor_finish_line()` | L9989 | 4 |
| `_editor_handle_resize` | `_editor_handle_resize()` | L9997 | 2 |
| `_editor_read_raw_byte` | `_editor_read_raw_byte()` | L10005 | 2 |
| `_editor_read_byte` | `_editor_read_byte()` | L10024 | 10 |
| `_editor_read_csi` | `_editor_read_csi()` | L10038 | 2 |
| `_editor_move_vertical` | `_editor_move_vertical()` | L10056 | 2 |
| `_act_submit` | `_act_submit()` | L10082 | 0 |
| `_act_ctrl_c` | `_act_ctrl_c()` | L10088 | 0 |
| `_act_ctrl_d` | `_act_ctrl_d()` | L10094 | 0 |
| `_act_newline` | `_act_newline()` | L10101 | 0 |
| `_act_backspace` | `_act_backspace()` | L10109 | 0 |
| `_act_delete` | `_act_delete()` | L10119 | 0 |
| `_act_esc` | `_act_esc()` | L10127 | 0 |
| `_editor_apply_action` | `_editor_apply_action()` | L10155 | 6 |
| `_editor_move_horizontal` | `_editor_move_horizontal()` | L10161 | 2 |
| `_editor_handle_csi` | `_editor_handle_csi()` | L10172 | 2 |
| `_editor_handle_escape` | `_editor_handle_escape()` | L10186 | 2 |
| `_editor_try_fast_append` | `_editor_try_fast_append()` | L10196 | 2 |
| `_editor_insert_char` | `_editor_insert_char()` | L10208 | 2 |
| `_editor_print_prompt` | `_editor_print_prompt()` | L10226 | 2 |
| `_editor_init_state` | `_editor_init_state()` | L10237 | 2 |
| `_editor_dispatch_byte` | `_editor_dispatch_byte()` | L10255 | 2 |
| `_editor_run_loop` | `_editor_run_loop()` | L10270 | 2 |
| `read_line_interactive` | `read_line_interactive()` | L10288 | 10 |
| `read_secret_or_cancel` | `read_secret_or_cancel()` | L10326 | 4 |
| `read_line_or_cancel` | `read_line_or_cancel()` | L10333 | 2 |
| `_read_prompt_or_cancel` | `_read_prompt_or_cancel()` | L10338 | 4 |
| `_visible_width` | `_visible_width()` | L10380 | 8 |
| `_get_markdown_term_cols` | `_get_markdown_term_cols()` | L10389 | 2 |
| `_sum_widths` | `_sum_widths()` | L10403 | 2 |
| `_lock_narrow_columns` | `_lock_narrow_columns()` | L10410 | 2 |
| `_balance_col_remainder` | `_balance_col_remainder()` | L10430 | 2 |
| `_distribute_wide_columns` | `_distribute_wide_columns()` | L10459 | 2 |
| `_allocate_table_col_widths` | `_allocate_table_col_widths()` | L10474 | 2 |
| `_update_active_sgr` | `_update_active_sgr()` | L10490 | 2 |
| `_break_long_token` | `_break_long_token()` | L10500 | 2 |
| `_wrap_words_raw` | `_wrap_words_raw()` | L10529 | 2 |
| `_wrap_table_cell` | `_wrap_table_cell()` | L10568 | 4 |
| `_split_table_row` | `_split_table_row()` | L10586 | 2 |
| `_parse_table_alignment` | `_parse_table_alignment()` | L10594 | 2 |
| `_align_cell` | `_align_cell()` | L10613 | 4 |
| `_format_table_row_cells` | `_format_table_row_cells()` | L10630 | 2 |
| `_render_wrapped_grid_row` | `_render_wrapped_grid_row()` | L10646 | 2 |
| `_collect_table_metrics` | `_collect_table_metrics()` | L10668 | 2 |
| `_resolve_card_headers` | `_resolve_card_headers()` | L10685 | 2 |
| `_render_markdown_table_cards` | `_render_markdown_table_cards()` | L10697 | 2 |
| `_max_row_cols` | `_max_row_cols()` | L10727 | 2 |
| `_assemble_grid_table` | `_assemble_grid_table()` | L10736 | 2 |
| `_render_markdown_table` | `_render_markdown_table()` | L10751 | 2 |
| `_md_color` | `_md_color()` | L10774 | 18 |
| `_format_link_span` | `_format_link_span()` | L10779 | 2 |
| `format_inline_markdown` | `format_inline_markdown()` | L10787 | 10 |
| `_format_header_line` | `_format_header_line()` | L10824 | 2 |
| `_format_blockquote_line` | `_format_blockquote_line()` | L10843 | 2 |
| `_format_list_line` | `_format_list_line()` | L10854 | 2 |
| `_format_block_line` | `_format_block_line()` | L10879 | 2 |
| `_format_code_block_line` | `_format_code_block_line()` | L10908 | 0 |
| `_format_code_fence_header` | `_format_code_fence_header()` | L10915 | 2 |
| `_flush_markdown_table_buf` | `_flush_markdown_table_buf()` | L10923 | 2 |
| `render_markdown` | `render_markdown()` | L10930 | 4 |
| `_init_standalone_markdown_colors` | `_init_standalone_markdown_colors()` | L10964 | 0 |
| `extract_basename` | `extract_basename()` | L11007 | 6 |
| `truncate_text` | `truncate_text()` | L11018 | 14 |
| `_format_line_range` | `_format_line_range()` | L11033 | 4 |
| `_summary_file_base` | `_summary_file_base()` | L11048 | 6 |
| `_summary_read_file` | `_summary_read_file()` | L11054 | 0 |
| `_summary_write_file` | `_summary_write_file()` | L11060 | 0 |
| `_summary_edit_file` | `_summary_edit_file()` | L11068 | 0 |
| `_summary_run_shell` | `_summary_run_shell()` | L11081 | 0 |
| `_summary_list_dir` | `_summary_list_dir()` | L11087 | 0 |
| `_summary_pattern_and_path` | `_summary_pattern_and_path()` | L11093 | 4 |
| `_summary_grep` | `_summary_grep()` | L11103 | 0 |
| `_summary_glob` | `_summary_glob()` | L11104 | 0 |
| `_format_subagent_tag` | `_format_subagent_tag()` | L11106 | 4 |
| `_summary_invoke_subagent` | `_summary_invoke_subagent()` | L11111 | 0 |
| `_summary_fetch_url` | `_summary_fetch_url()` | L11121 | 0 |
| `_summary_generic_tool` | `_summary_generic_tool()` | L11127 | 0 |
| `format_tool_summary` | `format_tool_summary()` | L11151 | 4 |
| `format_tool_call` | `format_tool_call()` | L11161 | 2 |
| `tool_call_gap` | `tool_call_gap()` | L11171 | 2 |
| `_format_dim_status` | `_format_dim_status()` | L11176 | 6 |
| `format_thinking_status` | `format_thinking_status()` | L11185 | 4 |
| `format_running_status` | `format_running_status()` | L11191 | 2 |
| `finalize_thinking_line` | `finalize_thinking_line()` | L11197 | 2 |
| `clear_thinking_line` | `clear_thinking_line()` | L11202 | 10 |
| `_can_show_startup_status` | `_can_show_startup_status()` | L11209 | 6 |
| `_format_startup_status_line` | `_format_startup_status_line()` | L11217 | 4 |
| `startup_status_step` | `startup_status_step()` | L11224 | 4 |
| `startup_status_update_last` | `startup_status_update_last()` | L11233 | 2 |
| `startup_status_clear` | `startup_status_clear()` | L11242 | 2 |
| `format_retry_status` | `format_retry_status()` | L11254 | 2 |
| `_format_dim_line` | `_format_dim_line()` | L11259 | 4 |
| `format_doom_loop_warning` | `format_doom_loop_warning()` | L11268 | 4 |
| `format_doom_loop_stop` | `format_doom_loop_stop()` | L11278 | 4 |
| `format_subagent_start` | `format_subagent_start()` | L11287 | 2 |
| `format_subagent_tool_call` | `format_subagent_tool_call()` | L11297 | 2 |
| `format_subagent_finish` | `format_subagent_finish()` | L11306 | 4 |
| `slow_print` | `slow_print()` | L11316 | 2 |
| `show_banner` | `show_banner()` | L11343 | 2 |
| `format_duration` | `format_duration()` | L11414 | 2 |
| `format_number_comma` | `format_number_comma()` | L11436 | 8 |
| `_format_stats_header` | `_format_stats_header()` | L11449 | 2 |
| `_format_stats_activity` | `_format_stats_activity()` | L11476 | 2 |
| `_format_stats_tokens` | `_format_stats_tokens()` | L11496 | 2 |
| `_format_stats_tools` | `_format_stats_tools()` | L11521 | 2 |
| `_format_stats_compaction` | `_format_stats_compaction()` | L11543 | 2 |
| `format_session_stats` | `format_session_stats()` | L11558 | 2 |
| `_extract_message_text_preview` | `_extract_message_text_preview()` | L11576 | 2 |
| `_find_recent_session_exchanges` | `_find_recent_session_exchanges()` | L11603 | 2 |
| `format_session_resume_summary` | `format_session_resume_summary()` | L11646 | 4 |
| `_decode_cli_utf8` | `_decode_cli_utf8()` | L11697 | 2 |
| `_consume_cli_value` | `_consume_cli_value()` | L11705 | 2 |
| `parse_cli_args` | `parse_cli_args()` | L11715 | 2 |
| `_activate_resumed_session` | `_activate_resumed_session()` | L11746 | 2 |
| `_find_latest_cwd_session_id` | `_find_latest_cwd_session_id()` | L11758 | 2 |
| `init_startup_session` | `init_startup_session()` | L11767 | 2 |
| `run_prompt_mode` | `run_prompt_mode()` | L11807 | 2 |
| `handle_openai_switch` | `handle_openai_switch()` | L11826 | 2 |
| `init_application` | `init_application()` | L11911 | 2 |
| `complete_interrupted_tool_results` | `complete_interrupted_tool_results()` | L11991 | 6 |
| `_handle_request_interrupt` | `_handle_request_interrupt()` | L12015 | 2 |
| `_execute_response_blocks` | `_execute_response_blocks()` | L12029 | 2 |
| `run_request_loop` | `run_request_loop()` | L12077 | 2 |
| `execute_user_turn` | `execute_user_turn()` | L12139 | 2 |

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
| `_task_completion_rules` | `_task_completion_rules()` | L25 | 0 |
| `_tool_boundaries_rules` | `_tool_boundaries_rules()` | L90 | 0 |
| `_security_rules` | `_security_rules()` | L122 | 0 |
| `_main_intro` | `_main_intro()` | L143 | 4 |
| `_plan_intro` | `_plan_intro()` | L160 | 4 |
| `_build_intro` | `_build_intro()` | L173 | 4 |
| `_compose_prompt_rules` | `_compose_prompt_rules()` | L187 | 4 |
| `get_subagent_base_prompt` | `get_subagent_base_prompt()` | L208 | 0 |
| `_resolve_prompt_system_info` | `_resolve_prompt_system_info()` | L214 | 2 |
| `_resolve_prompt_os_cpu` | `_resolve_prompt_os_cpu()` | L226 | 4 |
| `_resolve_prompt_env_rules` | `_resolve_prompt_env_rules()` | L238 | 4 |
| `_append_project_context` | `_append_project_context()` | L246 | 4 |
| `build_system_prompt` | `build_system_prompt()` | L259 | 2 |
| `build_subagent_prompt` | `build_subagent_prompt()` | L267 | 2 |
| `get_subagent_system_prompt` | `get_subagent_system_prompt()` | L279 | 2 |
| `get_subagent_initial_prompt` | `get_subagent_initial_prompt()` | L287 | 2 |
| `get_subagent_countdown_note` | `get_subagent_countdown_note()` | L293 | 4 |
| `get_subagent_graceful_exit_warning` | `get_subagent_graceful_exit_warning()` | L298 | 2 |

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
| `_session_scratch_base_dir` | `_session_scratch_base_dir()` | L288 | 2 |
| `get_session_scratch_dir` | `get_session_scratch_dir()` | L293 | 2 |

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
