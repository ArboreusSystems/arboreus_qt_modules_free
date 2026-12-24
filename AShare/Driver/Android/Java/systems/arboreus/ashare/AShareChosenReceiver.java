/* -------------------------------------------------------------------
 *  @doc
 *  @notice Target chosen in the system share sheet
 *
 *  @copyright Arboreus (http://arboreus.systems)
 *  @author Alexandr Kirilov (http://alexandr.kirilov.me)
 *  @created 22/12/2026
 * */// --------------------------------------------------------------

package systems.arboreus.ashare;

import android.content.BroadcastReceiver;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import android.service.chooser.ChooserResult;


// -----------
/*
	Receives the target chosen in the system share sheet. Used only by
	AShareAndroid.mShareText, the secure picker knows its target itself.

	The system adds the choice to the intent of this receiver and sends it as a
	broadcast. There is no broadcast after a cancel.

	The receiver is not exported: other applications can't send a false result.
*/

public final class AShareChosenReceiver extends BroadcastReceiver {

	// -----------
	/*
		Finds the chosen target and ends the sharing as completed. The reported
		type is:
		- package name of the chosen application;
		- "copy" for the copy button of the share sheet, on API 35 and later
		  only;
		- empty string for anything else.
	*/

	@Override
	public void onReceive(Context inContext, Intent inIntent) {

		if (inIntent == null) {
			AShareAndroid.mFinish(false, "");
			return;
		}

		ComponentName oComponent = null;
		String oType = "";

		if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
			ChooserResult oResult = inIntent.getParcelableExtra(
				Intent.EXTRA_CHOOSER_RESULT, ChooserResult.class
			);
			if (oResult != null) {
				oComponent = oResult.getSelectedComponent();
				if (oResult.getType() == ChooserResult.CHOOSER_RESULT_COPY) {
					oType = "copy";
				}
			}
		}

		if (oComponent == null) {
			oComponent = mChosenComponent(inIntent);
		}
		if (oComponent != null) {
			oType = oComponent.getPackageName();
		}

		AShareAndroid.mFinish(true, oType);
	}


	// -----------
	/*
		Returns the chosen component by the call suitable for the version of
		Android, or null when there is none. Used before API 35, and after it
		when the new result has no component.
	*/

	@SuppressWarnings("deprecation")
	private static ComponentName mChosenComponent(Intent inIntent) {

		if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
			return inIntent.getParcelableExtra(Intent.EXTRA_CHOSEN_COMPONENT, ComponentName.class);
		}
		return inIntent.getParcelableExtra(Intent.EXTRA_CHOSEN_COMPONENT);
	}
}
