<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Models\Consultation;
use App\Models\CurationItem;
use App\Models\Order;
use App\Models\Practitioner;
use App\Models\Product;
use App\Models\SafetyEntry;
use App\Models\UmkmProfile;
use App\Models\User;
use App\Models\Verification;
use App\Services\VerificationService;
use Illuminate\Http\Request;

class AdminDashboardController extends Controller
{
    public function __invoke()
    {
        $monthStart = now()->startOfMonth();

        return $this->ok([
            'queues' => [
                'products_pending' => Product::where('status', 'pending_review')->count(),
                'umkm_pending' => UmkmProfile::where('status', 'pending')->count(),
                'practitioners_pending' => Practitioner::where('status', 'pending')->count(),
                'curation_open' => CurationItem::where('status', 'open')->count(),
                'safety_draft' => SafetyEntry::where('is_draft', true)->count(),
            ],
            // North Star: jumlah Cek Dulu yang diselesaikan per bulan
            'north_star' => [
                'cek_dulu_this_month' => Verification::where('source', 'external_scan')->where('created_at', '>=', $monthStart)->count(),
                'cek_dulu_total' => Verification::where('source', 'external_scan')->count(),
            ],
            'marketplace' => [
                'products_published' => Product::where('status', 'published')->count(),
                'products_suspended' => Product::where('status', 'suspended')->count(),
                'umkm_verified' => UmkmProfile::where('status', 'verified')->count(),
                'orders_this_month' => Order::where('created_at', '>=', $monthStart)->whereNotIn('status', ['cancelled'])->count(),
                'gmv_this_month' => (int) Order::where('created_at', '>=', $monthStart)->whereIn('status', ['paid', 'processing', 'shipped', 'completed'])->sum('subtotal'),
                'commission_this_month' => (int) Order::where('created_at', '>=', $monthStart)->whereIn('status', ['paid', 'processing', 'shipped', 'completed'])->sum('commission'),
                'complete_data_pct' => $this->completeDataPct(),
            ],
            'consultations' => [
                'this_month' => Consultation::where('created_at', '>=', $monthStart)->count(),
                'completed' => Consultation::where('status', 'completed')->count(),
                'practitioners_verified' => Practitioner::where('status', 'verified')->count(),
            ],
            'users' => User::selectRaw('role, count(*) as total')->groupBy('role')->pluck('total', 'role'),
        ]);
    }

    /** Persentase produk mitra (tayang) berdata label lengkap — metrik pendukung. */
    private function completeDataPct(): float
    {
        $total = Product::where('status', 'published')->count();
        if ($total === 0) {
            return 0.0;
        }
        $complete = Product::where('status', 'published')
            ->whereHas('latestVerification', fn ($q) => $q->where('score_p', '>=', 1))
            ->count();

        return round($complete / $total * 100, 1);
    }

    /** Terapkan ulang basis pengetahuan terbaru ke seluruh produk aktif. */
    public function reverifyAll(Request $request, VerificationService $verifier)
    {
        $summary = $verifier->reverifyAll($request->user());

        return $this->ok($summary, "Pemeriksaan ulang selesai: {$summary['checked']} produk, {$summary['changed']} berubah, {$summary['suspended']} ditangguhkan.");
    }
}
