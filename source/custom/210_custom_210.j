//TESH.scrollpos=0
//TESH.alwaysfold=0
module ItemSplitConfig /* v1.0a -- related: hiveworkshop.com/threads/bag-v1-6-1.252002/

    If no specific limit is defined the default split amount will be "1".
    Also, if the item does have less stacks than the defined amount it will also result in an "1" amount split.
*/

//! novjass

struct ItemSplit
        
        static method operator [] takes integer itemType returns integer
            // returns split amount for this item type
        
        static method exists takes integer itemType returns boolean
            // returns if a split amount was defined

        static method SetSplitAmount takes integer itemType, integer amount returns nothing
            // only here in this onInit allowed to be used
//! endnovjass

    private static method onInit takes nothing returns nothing

        // Example for big healing potion:
        //call SetSplitAmount('pghe', 2)
        
    endmethod
endmodule