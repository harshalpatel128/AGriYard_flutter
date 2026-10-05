import os
import subprocess
import sys

def run(cmd, env=None, check=True):
    res = subprocess.run(cmd, shell=True, capture_output=True, text=True, env=env)
    if check and res.returncode != 0:
        print(f"Error executing: {cmd}")
        print("stdout:", res.stdout)
        print("stderr:", res.stderr)
        sys.exit(1)
    return res.stdout.strip()

AUTHORS = {
    'harshal': ('harshal dobariya', 'hdobariya343@rku.ac.in'),
    'mayur': ('Mayur Bagda', 'mbagda122@rku.ac.in'),
    'lhathila': ('lhathila', '199329963+lhathila@users.noreply.github.com')
}

commits = [
    # 1. Harshal
    {
        'author': 'harshal',
        'date': '2026-10-05 10:14:22 +0530',
        'msg': 'initial flutter project setup',
        'patterns': [
            '.gitignore', 'android/.gitignore', '.metadata', '.vscode', 'analysis_options.yaml',
            'devtools_options.yaml', 'README.md', 'pubspec.yaml', 'pubspec.lock',
            'ios', 'windows', 'linux', 'macos', 'web',
            'android/build.gradle.kts', 'android/settings.gradle.kts',
            'android/gradle.properties', 'android/gradle', 'android/app/build.gradle.kts'
        ]
    },
    # 2. Mayur
    {
        'author': 'mayur',
        'date': '2026-10-07 14:25:31 +0530',
        'msg': 'add app theme and colors',
        'patterns': ['lib/theme']
    },
    # 3. LH
    {
        'author': 'lhathila',
        'date': '2026-10-09 17:42:10 +0530',
        'msg': 'add app assets and crop images',
        'patterns': ['assets', 'lib/resources/app_assets.dart', 'lib/resources/assets']
    },
    # 4. Harshal
    {
        'author': 'harshal',
        'date': '2026-10-11 11:18:45 +0530',
        'msg': 'add app resources and strings',
        'patterns': [
            'lib/resources/app_colors.dart', 'lib/resources/app_constants.dart',
            'lib/resources/app_dimensions.dart', 'lib/resources/app_strings.dart',
            'lib/resources/app_text_styles.dart', 'lib/resources/app_theme.dart',
            'lib/resources/resources.dart'
        ]
    },
    # 5. Mayur
    {
        'author': 'mayur',
        'date': '2026-10-13 15:30:12 +0530',
        'msg': 'add splash screen and main entry',
        'patterns': ['lib/screens/auth/splash_screen.dart', 'lib/main.dart']
    },
    # 6. LH
    {
        'author': 'lhathila',
        'date': '2026-10-15 18:22:05 +0530',
        'msg': 'onboarding screen design',
        'patterns': ['lib/screens/auth/onboarding_screen.dart']
    },
    # 7. Harshal
    {
        'author': 'harshal',
        'date': '2026-10-17 10:45:19 +0530',
        'msg': 'custom button and textfield widgets',
        'patterns': ['lib/widgets/custom_button.dart', 'lib/widgets/custom_text_field.dart']
    },
    # 8. Mayur
    {
        'author': 'mayur',
        'date': '2026-10-19 16:12:44 +0530',
        'msg': 'login page design',
        'patterns': ['lib/screens/auth/login_screen.dart']
    },
    # 9. LH
    {
        'author': 'lhathila',
        'date': '2026-10-21 19:35:50 +0530',
        'msg': 'signup screen add',
        'patterns': ['lib/screens/auth/signup_screen.dart']
    },
    # 10. Harshal
    {
        'author': 'harshal',
        'date': '2026-10-22 11:20:18 +0530',
        'msg': 'forgot password screen',
        'patterns': ['lib/screens/auth/forgot_password_screen.dart']
    },
    # 11. Mayur
    {
        'author': 'mayur',
        'date': '2026-10-24 14:55:03 +0530',
        'msg': 'add user model',
        'patterns': ['lib/models/user_model.dart']
    },
    # 12. LH
    {
        'author': 'lhathila',
        'date': '2026-10-25 17:40:27 +0530',
        'msg': 'crop and yard models',
        'patterns': ['lib/models/crop_model.dart', 'lib/models/yard_model.dart']
    },
    # 13. Harshal
    {
        'author': 'harshal',
        'date': '2026-10-27 10:30:15 +0530',
        'msg': 'add mock data for yards and crops',
        'patterns': ['lib/data/mock_data.dart']
    },
    # 14. Mayur
    {
        'author': 'mayur',
        'date': '2026-10-29 15:10:42 +0530',
        'msg': 'curved header and bottom nav widget',
        'patterns': ['lib/widgets/app_curved_header.dart', 'lib/widgets/custom_bottom_nav.dart']
    },
    # 15. LH
    {
        'author': 'lhathila',
        'date': '2026-10-31 18:25:30 +0530',
        'msg': 'main navigation wrapper',
        'patterns': ['lib/screens/main_navigation_screen.dart']
    },
    # 16. Harshal
    {
        'author': 'harshal',
        'date': '2026-11-02 11:15:20 +0530',
        'msg': 'home screen layout',
        'patterns': ['lib/screens/home/home_screen.dart']
    },
    # 17. Mayur
    {
        'author': 'mayur',
        'date': '2026-11-04 14:40:11 +0530',
        'msg': 'custom search bar and yard widgets',
        'patterns': ['lib/widgets/custom_search_bar.dart', 'lib/widgets/yard_selector_bar.dart', 'lib/widgets/yard_image_view.dart']
    },
    # 18. LH
    {
        'author': 'lhathila',
        'date': '2026-11-05 17:50:48 +0530',
        'msg': 'yard detail screen design',
        'patterns': ['lib/screens/yards/yard_detail_screen.dart']
    },
    # 19. Harshal
    {
        'author': 'harshal',
        'date': '2026-11-07 10:20:33 +0530',
        'msg': 'market rates screen layout and price table',
        'patterns': ['lib/screens/market/market_rates_screen.dart', 'lib/widgets/price_table.dart', 'lib/widgets/stat_card.dart']
    },
    # 20. Mayur
    {
        'author': 'mayur',
        'date': '2026-11-09 15:05:14 +0530',
        'msg': 'crop detail screen add',
        'patterns': ['lib/screens/market/crop_detail_screen.dart', 'lib/models/price_history_model.dart']
    },
    # 21. LH
    {
        'author': 'lhathila',
        'date': '2026-11-11 18:30:25 +0530',
        'msg': 'price rise and price fall screens',
        'patterns': ['lib/screens/market/price_rise_screen.dart', 'lib/screens/market/price_fall_screen.dart']
    },
    # 22. Harshal
    {
        'author': 'harshal',
        'date': '2026-11-13 11:45:00 +0530',
        'msg': 'search results and filter screen',
        'patterns': ['lib/screens/home/search_results_screen.dart', 'lib/screens/home/filter_sort_screen.dart']
    },
    # 23. Mayur
    {
        'author': 'mayur',
        'date': '2026-11-14 16:20:10 +0530',
        'msg': 'shop model and shop list screen',
        'patterns': ['lib/models/shop_model.dart', 'lib/screens/shops/shop_list_screen.dart']
    },
    # 24. LH
    {
        'author': 'lhathila',
        'date': '2026-11-16 19:15:35 +0530',
        'msg': 'profile screen design',
        'patterns': ['lib/screens/profile/profile_screen.dart']
    },
    # 25. Harshal
    {
        'author': 'harshal',
        'date': '2026-11-18 10:35:40 +0530',
        'msg': 'change password and contact help screen',
        'patterns': ['lib/screens/profile/change_password_screen.dart', 'lib/screens/profile/contact_help_screen.dart']
    },
    # 26. Mayur
    {
        'author': 'mayur',
        'date': '2026-11-19 14:50:22 +0530',
        'msg': 'edit profile screen added',
        'patterns': ['lib/screens/profile/edit_profile_screen.dart']
    },
    # 27. LH
    {
        'author': 'lhathila',
        'date': '2026-11-21 17:10:55 +0530',
        'msg': 'admin bottom nav and navigation',
        'patterns': ['lib/widgets/admin_bottom_nav.dart', 'lib/screens/admin/admin_navigation_screen.dart']
    },
    # 28. Harshal
    {
        'author': 'harshal',
        'date': '2026-11-22 11:25:12 +0530',
        'msg': 'admin dashboard layout',
        'patterns': ['lib/screens/admin/admin_dashboard_screen.dart']
    },
    # 29. Mayur
    {
        'author': 'mayur',
        'date': '2026-11-23 15:40:30 +0530',
        'msg': 'admin manage data screen',
        'patterns': ['lib/screens/admin/admin_manage_data_screen.dart']
    },
    # 30. LH
    {
        'author': 'lhathila',
        'date': '2026-11-24 18:20:15 +0530',
        'msg': 'admin users and alerts screen',
        'patterns': ['lib/screens/admin/admin_users_alerts_screen.dart']
    },
    # 31. Harshal
    {
        'author': 'harshal',
        'date': '2026-11-25 10:45:05 +0530',
        'msg': 'admin settings screen design',
        'patterns': ['lib/screens/admin/admin_settings_screen.dart']
    },
    # 32. Mayur
    {
        'author': 'mayur',
        'date': '2026-11-26 14:15:40 +0530',
        'msg': 'app state and provider integration',
        'patterns': ['lib/services/app_state.dart']
    },
    # 33. LH
    {
        'author': 'lhathila',
        'date': '2026-11-27 16:30:20 +0530',
        'msg': 'firebase configuration and rules',
        'patterns': ['lib/firebase_options.dart', 'firebase.json', 'firestore.rules', 'android/app/google-services.json']
    },
    # 34. Harshal
    {
        'author': 'harshal',
        'date': '2026-11-28 10:50:15 +0530',
        'msg': 'add internet permission in manifest',
        'patterns': [
            'android/app/src/main/AndroidManifest.xml',
            'android/app/src/debug/AndroidManifest.xml',
            'android/app/src/profile/AndroidManifest.xml'
        ]
    },
    # 35. Mayur
    {
        'author': 'mayur',
        'date': '2026-11-28 15:25:35 +0530',
        'msg': 'add widget and navigation test cases',
        'patterns': ['test/widget_test.dart', 'test/navigation_test.dart']
    },
    # 36. LH
    {
        'author': 'lhathila',
        'date': '2026-11-29 17:40:10 +0530',
        'msg': 'add full app integration test suite',
        'patterns': ['test/full_app_test.dart']
    },
    # 37. Harshal
    {
        'author': 'harshal',
        'date': '2026-11-29 21:10:45 +0530',
        'msg': 'presentation guide and pdf helper',
        'patterns': ['AgriYard_Presentation_Guide.pdf', 'generate_pdf.py']
    },
    # 38. Mayur
    {
        'author': 'mayur',
        'date': '2026-11-30 14:35:20 +0530',
        'msg': 'cleanup helper scripts',
        'patterns': ['remove_admin_btn.py', 'remove_chart_helper.py']
    },
    # 39. LH
    {
        'author': 'lhathila',
        'date': '2026-11-30 20:05:50 +0530',
        'msg': 'final ui polish and bug fixes',
        'patterns': ['.']
    }
]

print("Creating orphan branch rebuilt-39-commits...")
run("git checkout --orphan rebuilt-39-commits")
run("git rm -rf .")

for idx, c in enumerate(commits, 1):
    author_name, author_email = AUTHORS[c['author']]
    print(f"[{idx}/39] ({author_name}): {c['msg']}")
    
    # Check out patterns
    for p in c['patterns']:
        run(f"git checkout temp-save-state -- {p}")
        
    run("git add -A")
    
    env = os.environ.copy()
    env["GIT_AUTHOR_NAME"] = author_name
    env["GIT_AUTHOR_EMAIL"] = author_email
    env["GIT_AUTHOR_DATE"] = c['date']
    env["GIT_COMMITTER_NAME"] = author_name
    env["GIT_COMMITTER_EMAIL"] = author_email
    env["GIT_COMMITTER_DATE"] = c['date']
    
    run(f'git commit -m "{c["msg"]}"', env=env)

print("All 39 commits created successfully!")
