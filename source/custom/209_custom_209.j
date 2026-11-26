//TESH.scrollpos=0
//TESH.alwaysfold=0
module ItemStackConfig /* v1.0a -- related: hiveworkshop.com/threads/bag-v1-6-1.252002/

    If no specific limit is defined the DEFAULT_STACK_LIMIT will be applied.
   
*/

    public static constant integer DEFAULT_STACK_LIMIT = 25 
        
//! novjass

struct ItemStack

        static method operator [] takes integer itemType returns integer
            // returns stack limit for this item type
        
        static method exists takes integer itemType returns boolean
            // returns if a stack limit was defined
        
         static method SetStackLimit takes integer itemType, integer limit returns nothing
            // only here in this onInit allowed to be used
//! endnovjass

    private static method onInit takes nothing returns nothing
        call SetStackLimit('I018', 5)
        call SetStackLimit('I017', 3)
        call SetStackLimit('I020', 5)
    endmethod
endmodule