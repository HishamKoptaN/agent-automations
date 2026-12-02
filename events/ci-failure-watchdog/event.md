---
name: ci-failure-watchdog
description: حدث مجرّد لا يخص محرّراً — يكتشف فشل GitHub Actions ويصلح الفشل الكودي الآمن تلقائياً كل 5 ساعات
---

# الحدث: مراقب فشل GitHub Actions

## الهوية
- `id`: `ci-failure-watchdog`
- `version`: `1.0`
- `trigger`: مجدول كل `5 hours` (أو webhook `workflow_run.completed`) — يحدّده المحرّر في `adapters/` لا هنا.
- `source`: `scripts/collect-ci.sh` يُخرج مصفوفة JSON مطابقة لـ `schema.json`.

## الحمولة (Payload)
كل عنصر يمثل آخر تشغيل فاشل لمستودع: `repo`، `run_id`، `workflow`، `conclusion`، `branch`، `url`، `failed_steps[].error_excerpt`، `classification` (`code_fixable` | `external`)، و`status`.

## عقد المستهلك (لكل وكيل، أياً كان محرّره)
1. **اجمع**: شغّل `./scripts/collect-ci.sh` واقرأ JSON؛ تجاهل ما ليس `status: "open"`.
2. **صنّف**: `external` (أسرار/صلاحيات/deploy/شبكة/فرع محمي مثل dev/prod/main) → أبلغ فقط لا تصلح. `code_fixable` → انتقل للإصلاح.
3. **شخّص**: اقرأ السجل بـ `gh run view <run_id> --log-failed` وحدّد الخطوة والسبب الجذري.
4. **أصلح فوراً** للفشل الكودي الآمن: أنشئ worktree منفصلاً وفرع `fix/<name>` من آخر `origin/dev` (أو الفرع الأساس للمستودع). لا تلمس عملاً غير مثبّت.
5. **تحقّق**: شغّل `flutter analyze`/`dart analyze`/`composer test` والاختبارات المعنية على `dev` فقط. لا commit إن فشل التحقق.
6. **التزام ذري**: Conventional Commits، ≤150 سطر، ≤5 ملفات. لا تُضعف الفحص ولا تعدّل اختباراً ليخضر بلا سبب.
7. **ادفع الفرع المؤقت فقط**: لا دمج، لا PR، لا لمس `prod`. إن وُجد `.agent-non-production` في جذر المستودع جاز الدمج في `dev` وحذف الفرع بعد نجاح الاختبارات.
8. **أبلغ** بملخص: المستودع، السبب، ما أُصلح (فرع + commit + نتيجة التحقق)، أو ما يحتاج تدخلاً يدوياً.

## حواجز أمان
- ممنوع: الفروع المحمية، `prod`، force-push، إعادة كتابة التاريخ، حذف فروع غير مدمجة، تعديل أسرار أو workflows بلا سبب، وحلقات إصلاح لا نهائية (محاولة واحدة لكل حدث).
- عند الغموض أو تعذّر التحقق: توقف وأبلغ، ولا تخترع إصلاحاً.

## ملاحظة المحايدة
لا يحتوي هذا الملف على أي استدعاء لأدوات OpenCode أو غيرها. المحرّر يقرأ هذا الحدث ويجد جدوله في `adapters/`.
