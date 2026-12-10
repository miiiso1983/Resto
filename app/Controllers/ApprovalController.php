<?php
namespace App\Controllers;

use App\Core\{Controller, Database, Auth, Response, ApprovalService, WorkflowEngine};

class ApprovalController extends Controller
{
    public function index(): void
    {
        // أي مستخدم لديه صلاحية الموافقات يستطيع رؤية جميع الطلبات المعلقة
        $legacyPending = Auth::can('approvals.decide')
            ? ApprovalService::allPending()
            : ApprovalService::pendingForCurrentUser();

        // دمج طلبات Workflow (الإجازات والسلف والتسويات) مع الموافقات التقليدية
        $workflowPending = [];
        if (Auth::can('approvals.decide') || Auth::can('workflow.decide')) {
            $workflowPending = WorkflowEngine::getPendingForUser((int)Auth::id());
        }

        $pending = [];
        foreach ($legacyPending as $p) {
            $p['source'] = 'legacy';
            $p['request_no'] = '#' . $p['id'];
            $p['title'] = ($p['entity_type'] ?? '') . ' #' . ($p['entity_id'] ?? '');
            $pending[] = $p;
        }
        foreach ($workflowPending as $p) {
            $p['source'] = 'workflow';
            $p['entity_type'] = $p['template_name'] ?? $p['template_code'] ?? 'workflow';
            $p['entity_id'] = $p['id'];
            $p['requester'] = $p['requester_name'] ?? '-';
            $p['step_title'] = $p['step']['title'] ?? '';
            $pending[] = $p;
        }
        // ترتيب حسب الأحدث
        usort($pending, fn (array $a, array $b): int => ((int)($b['id'] ?? 0)) <=> ((int)($a['id'] ?? 0)));

        $history = Database::query(
            "SELECT ar.*, aw.name AS workflow_name, u.full_name AS requester
             FROM legacy_approval_requests ar
             JOIN legacy_approval_workflows aw ON aw.id = ar.workflow_id
             LEFT JOIN users u ON u.id = ar.requested_by
             WHERE ar.status <> 'pending'
             ORDER BY ar.id DESC LIMIT 50"
        )->fetchAll();

        $this->view('approvals/index', [
            'title' => 'الموافقات', 'pending' => $pending, 'history' => $history,
        ]);
    }

    public function decide(string $id): void
    {
        $decision = $this->input('decision') === 'approved' ? 'approved' : 'rejected';
        $result = ApprovalService::decide((int)$id, $decision, (string)$this->input('notes'));

        if ($result === 'unauthorized') {
            $this->flash('danger', 'لا يحق لك اتخاذ قرار على هذا الطلب في مستواه الحالي.');
            Response::redirect('/approvals/' . (int)$id);
            return;
        }

        $labels = ['approved' => 'تمت الموافقة النهائية', 'rejected' => 'تم الرفض',
                   'pending' => 'تمت موافقتك — الطلب انتقل للمستوى التالي'];
        $this->flash($result === 'rejected' ? 'danger' : 'success', $labels[$result] ?? $result);
        Response::redirect('/approvals');
    }

    public function show(string $id): void
    {
        $request = Database::query(
            "SELECT ar.*, aw.name AS workflow_name, u.full_name AS requester
             FROM legacy_approval_requests ar
             JOIN legacy_approval_workflows aw ON aw.id = ar.workflow_id
             LEFT JOIN users u ON u.id = ar.requested_by
             WHERE ar.id = ?",
            [(int)$id]
        )->fetch();
        if (!$request) { Response::abort(404, 'طلب الموافقة غير موجود'); }

        $steps = Database::query(
            "SELECT s.*, r.name AS role_name
             FROM legacy_approval_steps s
             JOIN roles r ON r.id = s.role_id
             WHERE s.workflow_id = ?
             ORDER BY s.step_order",
            [(int)$request['workflow_id']]
        )->fetchAll();

        $actions = Database::query(
            "SELECT a.*, u.full_name AS decider
             FROM legacy_approval_actions a
             LEFT JOIN users u ON u.id = a.decided_by
             WHERE a.request_id = ?
             ORDER BY a.id",
            [(int)$id]
        )->fetchAll();

        $this->view('approvals/show', [
            'title'   => 'عرض طلب موافقة #' . $id,
            'request' => $request,
            'steps'   => $steps,
            'actions' => $actions,
        ]);
    }
}
