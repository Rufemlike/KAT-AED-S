// UI Grid & Coordinates (2048x2048 virtual canvas matching KAT monitor scale)
#define AEDS_GUI_GRID_W (safeZoneW * 0.55)
#define AEDS_GUI_GRID_H (AEDS_GUI_GRID_W * 4/3)
#define AEDS_GUI_GRID_X (safeZoneX + (safeZoneW - AEDS_GUI_GRID_W) / 2)
#define AEDS_GUI_GRID_Y (safeZoneY + (safeZoneH - AEDS_GUI_GRID_H) / 2)

#define AEDS_pxToScreen_X(X) ((X) / 2048 * AEDS_GUI_GRID_W + AEDS_GUI_GRID_X)
#define AEDS_pxToScreen_Y(Y) ((Y) / 2048 * AEDS_GUI_GRID_H + AEDS_GUI_GRID_Y)
#define AEDS_pxToScreen_W(W) ((W) / 2048 * AEDS_GUI_GRID_W)
#define AEDS_pxToScreen_H(H) ((H) / 2048 * AEDS_GUI_GRID_H)

#define AEDS_GRID_H ((((safeZoneW / safeZoneH) min 1.2) / 1.2) / 22)

// Unique IDDs & IDCs (72000 range, isolated from KAT 70000/71000)
#define IDC_AEDS_MONITOR            72000
#define IDC_AEDS_EKG                72001
#define IDC_AEDS_EKG_SLIDER         72002
#define IDC_AEDS_EKG_MIDTEXT        72003
#define IDC_AEDS_ELAPSEDTIME        72004
#define IDC_AEDS_TIME               72005
#define IDC_AEDS_MODE_BANNER        72006
#define IDC_AEDS_HR_VALUE           72007
#define IDC_AEDS_SHOCKS_VALUE       72008
#define IDC_AEDS_AUDIO_STATUS       72009
#define IDC_AEDS_STATUS_BAR         72010
#define IDC_AEDS_ENERGY_360         72011
#define IDC_AEDS_ENERGY_300         72012
#define IDC_AEDS_ENERGY_200         72013
#define IDC_AEDS_ENERGY_100         72014
#define IDC_AEDS_ENERGY_50          72015
#define IDC_AEDS_FEEDBACK_BG        72020
#define IDC_AEDS_FEEDBACK_TOP       72021
#define IDC_AEDS_FEEDBACK_MSG       72022
#define IDC_AEDS_CHARGE_BAR_BG      72023
#define IDC_AEDS_CHARGE_BAR_FILL    72024
#define IDC_AEDS_SHOCK_GLOW         72025
#define IDC_AEDS_CHARGE_LED         72026
#define IDC_AEDS_BTN_CANCEL         72027
#define IDC_AEDS_BTN_AUDIO          72028
