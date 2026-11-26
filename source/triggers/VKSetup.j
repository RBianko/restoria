function Trig_VKSetupActions takes nothing returns nothing
    // PASTE PLUGINS ON ME!
    // Set False to turn off the Votekick System
    set udg_VKCheck=true
    //  - - - 
    //  - - - - - - - - - - - - - - - - - - 
    //  - - - 
    // Votekick Session Time
    // The duration allowing players to kick the "victim"
    // Standard: 45
    set udg_VKSetup[0]=60
    //  - - - 
    //  - - - - - - - - - - - - - - - - - - 
    //  - - - 
    // Votekick Text Time
    // The time the text should display on the screen
    // Standard: 15
    set udg_VKSetup[1]=15
    //  - - - 
    //  - - - - - - - - - - - - - - - - - - 
    //  - - - 
    // Votekick All / Allies / Enemies
    // Allows you kick players depending on force
    // 0 : You can kick everyone
    // 1 : You can kick allies only
    // 2 or greater : You can kick enemies only
    // Standard: 0
    set udg_VKSetup[2]=1
    //  - - - 
    //  - - - - - - - - - - - - - - - - - - 
    //  - - - 
    // Show Timer Window
    // Show the countdown of the "Votekick Session Time"
    // 0 : Don't show Timer Window
    // 1 or greater : Show Timer Window
    // Standard: 1
    set udg_VKSetup[3]=1
    //  - - - 
    //  - - - - - - - - - - - - - - - - - - 
    //  - - - 
    // Show Messages
    // This can enable / disable all text displayed by the system
    // 0 : Disable Messages
    // 1 or greater : Enable Messages
    // Standard: 1
    set udg_VKSetup[4]=1
    //  - - - 
    //  - - - - - - - - - - - - - - - - - - 
    //  - - - 
    // Kick Requirements
    // "Yes Votes" has to be higher then or equal to "No Votes" + "Kick Requirements" to preform the kick
    // Example 1 : Kick Requirements = 1 | Yes = 2 | No = 1 | Kick = YES
    // Example 2 : Kick Requirements = 2 | Yes = 2 | No = 1 | Kick = NO
    // Example 3 : Kick Requirements = 1 | Yes = 2 | No = 2 | Kick = NO
    // Example 4 : Kick Requirements = 5 | Yes = 4 | No = 0 | Kick = NO
    // Standard: 1
    set udg_VKSetup[5]=6
    //  - - - 
    //  - - - - - - - - - - - - - - - - - - 
    //  - - - 
    // Secret Voting / Multiboard
    // 0 : Multiboard will not be displayed; Amount of votes will not be revealed before the end of the votekick session
    // 1 or greater : Multiboard will be displayed; Amount of votes will be revealed trough the votekick session
    // Standard: 1
    set udg_VKSetup[6]=1
    //  - - - 
    //  - - - - - - - - - - - - - - - - - - 
    //  - - - 
    // Force Kick
    // The Player #Number that can force / instant kick other players, without checking the conditions
    // Example 1 : Force Kick = 1 | Player 1 can preform Force Kick
    // Example 2 : Force Kick = 11 | Player 11 can preform Force Kick
    // Example 3 : Force Kick = 0 | Nobody can preform Force Kick
    // Standard: 0
    set udg_VKSetup[7]=0
    //  - - - 
    //  - - - - - - - - - - - - - - - - - - 
    //  - - - 
    // Abort / Stop / Cancel
    // The Player #Number that can use the -stop / -abort / -cancel commands to abort the current votekick session
    // Example 1 : Abort / Stop / Cancel = 1 | Player 1 can preform votekick Aborts
    // Example 2 : Abort / Stop / Cancel = 11 | Player 11 can preform votekick Aborts
    // Example 3 : Abort / Stop / Cancel = 0 | Nobody can preform votekick Aborts
    // Standard: 1 (Player #1)
    set udg_VKSetup[8]=0
    //  - - - 
    //  - - - - - - - - - - - - - - - - - - 
    //  - - - 
    // Anonymous Voting
    // 0 : The votes will only be revealed to players that can read your text message
    // 1 or greater : The votes will be revealed to everyone
    // Standard: 1
    set udg_VKSetup[9]=1
    //  - - - 
    //  - - - - - - - - - - - - - - - - - - 
    //  - - - 
    // Playing Players
    // The number of players starting from 1 to chosen number that can be kicked
    // Example 1 : You got all 12 slots in use | Player 6 & 12 is computers | You don't want to kick those computers | Set Playing Players = 11 and Unkickable Players = 6
    // Max Limit: 12
    // Standard: 8 (8 Players)
    set udg_VKSetup[10]=7
    //  - - - 
    //  - - - - - - - - - - - - - - - - - - 
    //  - - - 
    // Unkickable Players
    // Allow you to make player # 1-9 unkickable
    // Example 1 : You got all 12 slots in use | Player 6 & 12 is computers | You don't want to kick those computers | Set Playing Players = 11 and Unkickable Players = 6
    // Max Length: 9
    // Standard: 1458 (Player #1, Player #4, Player #5 and Player #8)
    set udg_VKSetup[11]=89
    //  - - - 
    //  - - - - - - - - - - - - - - - - - - 
    //  - - - 
    // Kicked Players Units
    // 0 : Keep all units owned by kicked players
    // 1 or greater : Remove all units owned by kicked players
    // Standard: 1
    set udg_VKSetup[12]=1
    //  - - - 
    //  - - - - - - - - - - - - - - - - - - 
    //  - - - 
    // Other Commands
    // This displays a message that the entered command was invaild
    // 0 : Does not display the error message
    // 1 or greater : Display the error message
    // NOTE: If you have other commands starting on "-" set this to "0"
    // Standard: 1
    set udg_VKSetup[13]=0
    //  - - - 
    //  - - - - - - - - - - - - - - - - - - 
    //  - - - 
    // Player Votes
    // The amount of votes every player can use during each votekick session
    // Standard: 1
    set udg_VKSetup[14]=1
    // Colors
    // Every player got 10 custom strings you can use to kick them
    // From 10-19 is for player 1 (Red) | From 20-29 is for player 2 (Blue)...
    // All strings are allowed for use, not just colors
    set udg_VKColors[10]="red"
    set udg_VKColors[20]="blue"
    set udg_VKColors[21]="aqua"
    set udg_VKColors[30]="teal"
    set udg_VKColors[40]="purple"
    set udg_VKColors[41]="violet"
    set udg_VKColors[50]="yellow"
    set udg_VKColors[60]="orange"
    set udg_VKColors[70]="green"
    set udg_VKColors[71]="lime"
    set udg_VKColors[80]="pink"
    set udg_VKColors[90]="gray"
    set udg_VKColors[91]="grey"
    set udg_VKColors[100]="light blue"
    set udg_VKColors[101]="lightblue"
    set udg_VKColors[102]="lb"
    set udg_VKColors[110]="dark green"
    set udg_VKColors[111]="darkgreen"
    set udg_VKColors[112]="dg"
    set udg_VKColors[120]="brown"
endfunction

function InitTrig_VKSetup takes nothing returns nothing
    set gg_trg_VKSetup=CreateTrigger()
    call TriggerAddAction(gg_trg_VKSetup, function Trig_VKSetupActions)
endfunction
