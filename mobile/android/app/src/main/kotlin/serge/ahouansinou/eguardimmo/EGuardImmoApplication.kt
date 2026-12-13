package serge.ahouansinou.eguardimmo

import android.app.Activity
import android.app.Application
import android.content.pm.ApplicationInfo
import android.os.Bundle
import android.view.WindowManager

class EGuardImmoApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        // Hors build debuggable : aucune capture d'écran ni aperçu dans la liste des tâches.
        // Posé sur chaque activité, y compris la fenêtre de paiement Stripe, qui ne passe pas par MainActivity.
        if (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0) return
        registerActivityLifecycleCallbacks(SecureWindows)
    }

    private object SecureWindows : ActivityLifecycleCallbacks {
        override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) {
            activity.window.setFlags(
                WindowManager.LayoutParams.FLAG_SECURE,
                WindowManager.LayoutParams.FLAG_SECURE,
            )
        }

        override fun onActivityStarted(activity: Activity) = Unit

        override fun onActivityResumed(activity: Activity) = Unit

        override fun onActivityPaused(activity: Activity) = Unit

        override fun onActivityStopped(activity: Activity) = Unit

        override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) = Unit

        override fun onActivityDestroyed(activity: Activity) = Unit
    }
}
