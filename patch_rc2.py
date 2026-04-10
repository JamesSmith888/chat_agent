"""
Surgical ResponsiveCenter wrapping: only replaces the `body:` opening line.
No bracket counting — just a simple string replace of the opening.
The key insight: adding `ResponsiveCenter(\n        child:` before the widget
expression leaves the CLOSING brackets unbalanced by one `)`
So we ALSO need to add a closing `)` before the Scaffold's closing `);`.

To avoid complex bracket matching, we use a DIFFERENT strategy:
For each page, we know the UNIQUE last few lines of the build() method,
and we can surgically add the extra `)` there.
"""

import re

RC_IMPORT = "import '../../../../core/responsive/responsive_center.dart';"


def add_import(content, import_line):
    if import_line in content:
        return content
    lines = content.split('\n')
    last_import = -1
    for i, line in enumerate(lines):
        if line.startswith('import '):
            last_import = i
    if last_import >= 0:
        lines.insert(last_import + 1, import_line)
    return '\n'.join(lines)


PAGES = [
    # (filepath, body_open_search_str, body_open_replace_str, scaffold_close_search, scaffold_close_replace)
    (
        'lib/features/settings/presentation/pages/settings_legal_page.dart',
        '      body: ListView(',
        '      body: ResponsiveCenter(\n        child: ListView(',
        '        ],\n      ),\n    );',
        '        ],\n        ),\n      ),\n    );',
    ),
    (
        'lib/features/settings/presentation/pages/settings_android_agent_page.dart',
        '      body: ListView(',
        '      body: ResponsiveCenter(\n        child: ListView(',
        # The closing of the body ListView in build()
        # It ends right before "  }" (close build method) at class's first helper
        # Find unique ending of the build() return
        None,  # will use generic approach
        None,
    ),
]

# Instead: use a totally different approach — for each file write a targeted
# sed-like replacement. Only change the OPENING body: line.
# The closing is handled by finding the unique content around the build() end.

SIMPLE_PAGES = {
    'lib/features/settings/presentation/pages/settings_legal_page.dart': {
        'open_from': '      body: ListView(',
        'open_to':   '      body: ResponsiveCenter(\n        child: ListView(',
        'close_from': '        ],\n      ),\n    );\n  }\n}',
        'close_to':   '        ],\n        ),\n      ),\n    );\n  }\n}',
    },
    'lib/features/settings/presentation/pages/settings_android_agent_page.dart': {
        'open_from': '      body: ListView(',
        'open_to':   '      body: ResponsiveCenter(\n        child: ListView(',
        'close_from': '        ],\n      ),\n    );\n  }\n}',
        'close_to':   '        ],\n        ),\n      ),\n    );\n  }\n}',
    },
    'lib/features/settings/presentation/pages/settings_page.dart': {
        'open_from': '      body: ListView(',
        'open_to':   '      body: ResponsiveCenter(\n        child: ListView(',
        'close_from': '          const SizedBox(height: 48),\n        ],\n      ),\n    );\n  }',
        'close_to':   '          const SizedBox(height: 48),\n        ],\n        ),\n      ),\n    );\n  }',
    },
    'lib/features/memory/presentation/pages/memory_page.dart': {
        'open_from': '      body: Column(',
        'open_to':   '      body: ResponsiveCenter(\n        child: Column(',
        'close_from': '  }\n}\n\nclass _TypeFilterChips',
        'close_to':   '  }\n}\n\nclass _TypeFilterChips',  # no change needed - body is Column
    },
    'lib/features/settings/presentation/pages/system_prompt_page.dart': {
        'open_from': '      body: Column(',
        'open_to':   '      body: ResponsiveCenter(\n        child: Column(',
        'close_from': None,
        'close_to': None,
    },
    'lib/features/mcp/presentation/pages/mcp_settings_page.dart': {
        'open_from': '      body: switch (state) {',
        'open_to':   '      body: ResponsiveCenter(\n        child: switch (state) {',
        'close_from': '      },\n    );\n  }\n\n  Future<void> _showAddDialog',
        'close_to':   '      },\n      ),\n    );\n  }\n\n  Future<void> _showAddDialog',
    },
    'lib/features/apiconfig/presentation/pages/apiconfig_settings_page.dart': {
        'open_from': '      body: switch (state) {',
        'open_to':   '      body: ResponsiveCenter(\n        child: switch (state) {',
        'close_from': '      },\n    );\n  }\n\n  // ── Navigation',
        'close_to':   '      },\n      ),\n    );\n  }\n\n  // ── Navigation',
    },
    'lib/features/subscriptions/presentation/pages/subscription_page.dart': {
        # Already fixed manually
        'open_from': None,
        'open_to': None,
        'close_from': None,
        'close_to': None,
    },
    'lib/features/subscriptions/presentation/pages/notification_inbox_page.dart': {
        'open_from': '      body: switch (state) {',
        'open_to':   '      body: ResponsiveCenter(\n        child: switch (state) {',
        'close_from': '      },\n    );\n  }\n\n  Future<void> _showDetail',
        'close_to':   '      },\n      ),\n    );\n  }\n\n  Future<void> _showDetail',
    },
    'lib/features/websearch/presentation/pages/websearch_settings_page.dart': {
        'open_from': '      body: switch (state) {',
        'open_to':   '      body: ResponsiveCenter(\n        child: switch (state) {',
        'close_from': '      },\n    );\n  }\n\n  Widget _buildBody',
        'close_to':   '      },\n      ),\n    );\n  }\n\n  Widget _buildBody',
    },
    'lib/features/marketplace/presentation/pages/marketplace_detail_page.dart': {
        'open_from': '      body: switch (detailState) {',
        'open_to':   '      body: ResponsiveCenter(\n        child: switch (detailState) {',
        'close_from': '      },\n    );\n  }\n\n  // ── Actions',
        'close_to':   '      },\n      ),\n    );\n  }\n\n  // ── Actions',
    },
    'lib/features/skills/presentation/pages/skill_settings_page.dart': {
        'open_from': '      body: switch (state) {',
        'open_to':   '      body: ResponsiveCenter(\n        child: switch (state) {',
        'close_from': '      },\n    );\n  }\n\n  Future<void> _showCreateDialog',
        'close_to':   '      },\n      ),\n    );\n  }\n\n  Future<void> _showCreateDialog',
    },
}


for filepath, spec in SIMPLE_PAGES.items():
    try:
        with open(filepath) as f:
            content = f.read()
        original = content

        content = add_import(content, RC_IMPORT)

        open_from = spec['open_from']
        open_to = spec['open_to']
        close_from = spec['close_from']
        close_to = spec['close_to']

        if open_from and open_from in content:
            content = content.replace(open_from, open_to, 1)
        elif open_from:
            print(f'  NOTFOUND open: {filepath}')

        if close_from and close_from in content:
            content = content.replace(close_from, close_to, 1)
        elif close_from:
            print(f'  NOTFOUND close: {filepath}')

        if content != original:
            with open(filepath, 'w') as f:
                f.write(content)
            print(f'OK  {filepath}')
        else:
            print(f'--  {filepath}')
    except Exception as e:
        import traceback
        traceback.print_exc()
        print(f'ERR {filepath}: {e}')


# Special case: onboarding_page — wrap Column in Center+ConstrainedBox
ONBOARDING = 'lib/features/onboarding/presentation/pages/onboarding_page.dart'
with open(ONBOARDING) as f:
    c = f.read()
orig = c
c = add_import(c, RC_IMPORT)
c = c.replace(
    "    return Scaffold(\n      body: SafeArea(\n        child: Padding(\n          padding: const EdgeInsets.symmetric(horizontal: 24),\n          child: Column(",
    "    return Scaffold(\n      body: SafeArea(\n        child: Center(\n          child: ConstrainedBox(\n            constraints: const BoxConstraints(maxWidth: 520),\n            child: Padding(\n              padding: const EdgeInsets.symmetric(horizontal: 24),\n              child: Column(",
    1
)
# Close the extra Center+ConstrainedBox at end of SafeArea
c = c.replace(
    "        ],\n      ),\n    );\n  }\n}",
    "        ],\n            ),\n          ),\n        ),\n      ),\n    );\n  }\n}",
    1
)
if c != orig:
    with open(ONBOARDING, 'w') as f:
        f.write(c)
    print(f'OK  {ONBOARDING}')
