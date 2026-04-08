/// Static legal text for Privacy Policy and Terms of Service.
///
/// Both English and Chinese versions are embedded here so the app works fully
/// offline and does not depend on a remote server for legal display.
///
/// UPDATE BEFORE PUBLISHING:
///   - Replace all "TODO" placeholders (contact email, effective date if needed).
///   - Mirror this content at the public URLs declared in AppConstants so that
///     Google Play Console / App Store Connect store-listing fields can be filled.
abstract final class LegalContent {
  // ── Privacy Policy ───────────────────────────────────────────────────────

  static const String privacyPolicyEn = '''
# Privacy Policy

*Last updated: March 2026*

This Privacy Policy describes how AI Assistant ("we", "us", or "our") collects,
uses, and protects your information when you use our mobile application ("App").

---

## 1. Information We Collect

**Account information** — When you register, we collect your username and email
address. Passwords are stored as one-way cryptographic hashes; they are never
accessible in plaintext.

**Conversation data** — We store your chat messages and conversation history on
our servers to provide a continuous cross-session experience. This includes your
input messages, AI-generated responses, and any files you attach.

**Device identifier** — We generate a unique device identifier (UUID) stored
locally on your device to manage anonymous usage quotas. This identifier is not
linked to your personal identity unless you create an account.

**API keys** — If you choose to supply your own AI-provider API keys, they are
encrypted with AES-256-GCM before being stored. We do not use your keys for any
purpose other than forwarding them to the provider you configured.

**Usage data** — We do not collect analytics, crash reports, or advertising
identifiers.

---

## 2. How We Use Your Data

We use the information we collect to:

- Provide and maintain the chat service
- Forward your messages to the AI provider you have configured
- Manage your account and preferences
- Enforce usage limits for anonymous (unauthenticated) users

---

## 3. Third-Party AI Providers

Your messages are processed by a third-party AI service depending on your
configuration:

| Mode | Data recipient |
|------|---------------|
| Platform default | Our designated platform AI service |
| Custom API key | The provider you configured (DeepSeek, OpenAI, Anthropic, Google, MiniMax, or custom) |

Each provider's own privacy policy governs how they handle your messages. We
encourage you to review the relevant provider's policy before use.

---

## 4. MCP Tool Servers

If you configure MCP (Model Context Protocol) tool servers, the AI may send
requests to those servers during conversations. We do not operate those servers;
their data handling is governed by their respective operators.

---

## 5. Data Retention

- **Account data**: retained until you delete your account.
- **Anonymous device data**: retained for service continuity; not linked to any
  personal identity.

---

## 6. Data Security

All data in transit is protected by TLS/HTTPS. Stored API keys are encrypted
with AES-256-GCM. Access tokens expire after 15 minutes; refresh tokens expire
after 7 days.

---

## 7. Your Rights

You have the right to:

- **Access** your personal data — contact us at the email below.
- **Delete** your account and all associated data — go to Settings → Delete
  Account.
- **Data portability** — export your conversation history via the in-app option.

---

## 8. Children's Privacy

This application is intended for users **18 years of age or older**. We do not
knowingly collect personal information from anyone under 18. If you believe we
have inadvertently done so, please contact us immediately and we will delete the
data.

---

## 9. Changes to This Policy

We may update this Privacy Policy periodically. Material changes will be
communicated within the App. Continued use after notification constitutes
acceptance of the revised policy.

---

## 10. Contact

For privacy-related enquiries or data requests:

**Email**: privacy@your-domain.com

*TODO: Replace with your actual contact email before publishing.*
''';

  static const String privacyPolicyZh = '''
# 隐私政策

*最后更新：2026 年 3 月*

本隐私政策说明 AI 助手（"我们"）在您使用本移动应用程序（"本应用"）时如何收集、使用和保护您的信息。

---

## 1. 我们收集的信息

**账号信息** — 注册时，我们收集您的用户名和电子邮箱。密码以单向哈希形式存储，任何人（包括我们）均无法获取明文密码。

**对话数据** — 我们将您的聊天消息和对话历史存储在服务器上，以提供跨会话的连续体验。包括您发送的消息、AI 生成的回复及您上传的文件。

**设备标识符** — 我们在您的设备上本地生成唯一设备标识符（UUID），用于管理匿名用户的使用额度。除非您创建账号，否则该标识符不与您的个人身份关联。

**API Key** — 如果您选择使用自己的 AI 服务商 API Key，它们在存储前将使用 AES-256-GCM 加密。我们不会将您的 API Key 用于任何其他目的，仅转发给您配置的 AI 服务商。

**使用数据** — 我们不收集分析数据、崩溃报告或广告标识符。

---

## 2. 我们如何使用您的数据

我们将收集的信息用于：

- 提供和维护聊天服务
- 将您的消息转发至您配置的 AI 服务商
- 管理您的账号和偏好设置
- 为匿名（未登录）用户执行使用次数限制

---

## 3. 第三方 AI 服务商

根据您的配置，您的消息将由第三方 AI 服务处理：

| 模式 | 数据接收方 |
|------|-----------|
| 平台默认 | 平台指定的 AI 服务 |
| 自定义 API Key | 您配置的服务商（DeepSeek、OpenAI、Anthropic、Google、MiniMax 或自定义） |

每个服务商均有其独立的隐私政策，约束其对您消息的处理方式。建议您在使用前查阅相关服务商的隐私政策。

---

## 4. MCP 工具服务器

如果您配置了 MCP（模型上下文协议）工具服务器，AI 可能在对话过程中向这些服务器发送请求。我们不运营这些服务器，其数据处理由各自运营方负责。

---

## 5. 数据保留

- **账号数据**：保留至您删除账号。
- **匿名设备数据**：为维持服务连续性而保留，不与个人身份关联。

---

## 6. 数据安全

所有传输中的数据均通过 TLS/HTTPS 保护。存储的 API Key 使用 AES-256-GCM 加密。访问令牌有效期 15 分钟，刷新令牌有效期 7 天。

---

## 7. 您的权利

您有权：

- **访问** 您的个人数据 — 通过以下邮件联系我们。
- **删除** 账号及所有相关数据 — 前往"设置 → 删除账号"。
- **数据可携带** — 通过应用内选项导出您的对话历史。

---

## 8. 未成年人保护

本应用仅面向 **18 周岁及以上**用户。我们不会故意收集未成年人的个人信息。如发现错误收集，请立即联系我们，我们将予以删除。

---

## 9. 政策变更

我们可能会定期更新本隐私政策。重大变更将在应用内进行通知。收到通知后继续使用即表示您接受修订后的政策。

---

## 10. 联系我们

如有隐私相关问题或数据请求：

**邮箱**：privacy@your-domain.com

*TODO：发布前请将上方邮箱替换为实际联系邮箱。*
''';

  // ── Terms of Service ─────────────────────────────────────────────────────

  static const String termsOfServiceEn = '''
# Terms of Service

*Last updated: March 2026*

Please read these Terms of Service ("Terms") carefully before using the AI
Assistant application ("App"). By using the App, you agree to be bound by these
Terms.

---

## 1. Eligibility

You must be at least **18 years of age** to use this App. By using the App, you
confirm that you are 18 or older. If you are under 18, do not use this App.

---

## 2. AI-Generated Content Disclaimer

**Important**: The App generates responses using third-party AI services.
AI-generated content:

- May be inaccurate, incomplete, or outdated.
- Does **not** constitute professional medical, legal, financial, or other
  specialist advice.
- Does not represent the views or opinions of the developer.
- Should not be the sole basis for important decisions.

Always verify critical information with qualified professionals.

---

## 3. Acceptable Use

You agree **not** to use the App to:

- Generate, distribute, or promote illegal content.
- Create content that sexualises, exploits, or harms minors (CSAM is strictly
  prohibited and will be reported to authorities).
- Harass, threaten, or harm any person.
- Violate any applicable laws or regulations.
- Circumvent the App's security or usage-limit mechanisms.
- Conduct automated bulk messaging or spam.

Violations may result in immediate account termination and reporting to
relevant authorities.

---

## 4. Your Account

You are responsible for:

- Maintaining the confidentiality of your account credentials.
- All activities that occur under your account.
- Notifying us immediately of any unauthorised access.

---

## 5. Third-Party API Keys

If you configure your own AI-provider API keys:

- You are solely responsible for compliance with that provider's terms of
  service.
- Any API costs incurred are your responsibility.
- We are not liable for charges, errors, or data handling by third-party
  providers.

---

## 6. MCP Tools

MCP tool servers are configured and operated by you. We are not responsible for
the actions, data handling, or reliability of any MCP server you connect.

---

## 7. Termination

We may suspend or terminate your account at our discretion, without prior
notice, for conduct that we believe violates these Terms or harms other users
or third parties.

You may delete your account at any time via Settings → Delete Account.

---

## 8. Disclaimer of Warranties

THE APP IS PROVIDED "AS IS" WITHOUT WARRANTIES OF ANY KIND, EXPRESS OR IMPLIED.
WE DO NOT WARRANT THAT THE APP WILL BE UNINTERRUPTED OR ERROR-FREE, OR THAT
AI-GENERATED CONTENT WILL BE ACCURATE OR SUITABLE FOR YOUR PURPOSES.

---

## 9. Limitation of Liability

TO THE MAXIMUM EXTENT PERMITTED BY APPLICABLE LAW, WE SHALL NOT BE LIABLE FOR
ANY INDIRECT, INCIDENTAL, SPECIAL, CONSEQUENTIAL, OR PUNITIVE DAMAGES ARISING
FROM YOUR USE OF OR INABILITY TO USE THE APP.

---

## 10. Changes to These Terms

We may modify these Terms at any time. Material changes will be communicated
within the App. Continued use following notification constitutes acceptance of
the revised Terms.

---

## 11. Contact

For questions about these Terms:

**Email**: support@your-domain.com

*TODO: Replace with your actual contact email before publishing.*
''';

  static const String termsOfServiceZh = '''
# 服务条款

*最后更新：2026 年 3 月*

使用 AI 助手应用（"本应用"）前，请仔细阅读本服务条款（"条款"）。使用本应用即表示您同意受本条款约束。

---

## 1. 使用资格

您必须年满 **18 周岁**才能使用本应用。使用本应用即表示您确认已年满 18 周岁。未满 18 周岁者请勿使用本应用。

---

## 2. AI 生成内容免责声明

**重要提示**：本应用通过第三方 AI 服务生成回复。AI 生成的内容：

- 可能不准确、不完整或已过时。
- **不构成**专业医疗、法律、财务或其他专业建议。
- 不代表开发者的观点或立场。
- 不应作为重要决策的唯一依据。

对于重要事项，请务必咨询具有资质的专业人士。

---

## 3. 禁止行为

您同意**不得**使用本应用：

- 生成、传播或推广违法内容。
- 创作性化、剥削或伤害未成年人的内容（严格禁止 CSAM，违者将向当局举报）。
- 骚扰、威胁或伤害任何人。
- 违反任何适用法律法规。
- 绕过本应用的安全或使用次数限制机制。
- 进行自动化批量发送消息或垃圾信息传播。

违反上述规定可能导致账号立即被终止，并可能向相关主管部门举报。

---

## 4. 您的账号

您有责任：

- 保管好账号凭据的保密性。
- 承担在您账号下发生的所有活动的责任。
- 在发现未授权访问时立即通知我们。

---

## 5. 第三方 API Key

如果您配置了自己的 AI 服务商 API Key：

- 您须自行负责遵守该服务商的服务条款。
- 由此产生的 API 费用由您自行承担。
- 我们对第三方服务商的收费、错误或数据处理不承担责任。

---

## 6. MCP 工具

MCP 工具服务器由您自行配置和运营。我们对您连接的任何 MCP 服务器的行为、数据处理或可靠性不承担责任。

---

## 7. 账号终止

对于违反本条款或对其他用户或第三方造成伤害的行为，我们保留自行决定在不事先通知的情况下暂停或终止账号的权利。

您可随时通过"设置 → 删除账号"自行删除账号。

---

## 8. 免责声明

本应用按"现状"提供，不提供任何明示或暗示的担保。我们不保证本应用无中断、无错误，也不保证 AI 生成内容的准确性或适用性。

---

## 9. 责任限制

在适用法律最大允许范围内，我们对因您使用或无法使用本应用而产生的任何间接、附带、特殊、后果性或惩罚性损害不承担责任。

---

## 10. 条款变更

我们可能随时修改本条款。重大变更将在应用内通知。收到通知后继续使用即表示接受修订后的条款。

---

## 11. 联系我们

如有关于本条款的问题：

**邮箱**：support@your-domain.com

*TODO：发布前请将上方邮箱替换为实际联系邮箱。*
''';
}
