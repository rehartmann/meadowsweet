with GNATCOLL.SQL;
with GNATCOLL.SQL.Exec;
with GNATCOLL.SQL.Postgres;
with GNATCOLL.SQL.Exec.Tasking;
with Meadowsweet.Persistence;
with Meadowsweet.Persistence.Queries;

package body Invoice_DB is

   use GNATCOLL.SQL;
   use GNATCOLL.SQL.Exec;
   use Meadowsweet.Persistence;
   use Meadowsweet.Persistence.Queries;

   function Create_Customer return access Meadowsweet.Inspectable_Bean'Class is
   begin
      return new Customer;
   end Create_Customer;

   Customer_Mappings : constant Bean_Mappings
     := (1 => Primary_Key_Mapping
         (Property_Path => "id",
          Column => "id",
          Table => "customers",
          Property_Type => Util.Beans.Objects.TYPE_INTEGER,
          Is_Auto_Generated => True));

   function Create_Item return access Meadowsweet.Inspectable_Bean'Class is
   begin
      return new Item;
   end Create_Item;

   Invoice_Mappings : constant Bean_Mappings
     := (Primary_Key_Mapping
           (Property_Path => "id",
            Column => "id",
            Table => "invoices",
            Property_Type => Util.Beans.Objects.TYPE_INTEGER,
            Is_Auto_Generated => True),
         Mapping
           (Property_Path => "recipient",
            Property_Type => Util.Beans.Objects.TYPE_BEAN,
            Table => "customers",
            Column => "customer_id",
            Factory => Create_Customer'Access),
         Primary_Key_Mapping
           (Property_Path => "customer.id",
            Column => "id",
            Table => "customers",
            Property_Type => Util.Beans.Objects.TYPE_INTEGER,
            Is_Auto_Generated => True),
         To_Many_Mapping
           (Property_Path => "items",
            Table => "items",
            Target_Column => "invoice_id",
            Factory => Create_Item'Access),
         Primary_Key_Mapping
           (Property_Path => "items.id",
            Column => "id",
            Table => "items",
            Property_Type => Util.Beans.Objects.TYPE_INTEGER,
            Is_Auto_Generated => True)
        );

   function Customer_From_Cursor (R : GNATCOLL.SQL.Exec.Forward_Cursor'Class)
                                 return Customer is
      Result : Customer;
   begin
      Result.Id := Integer_Value (R, 0);
      Result.Name := Unbounded_Value (R, 1);
      return Result;
   end Customer_From_Cursor;

   package Customer_Persistence is new Custom_Bean_Persistence
     (Bean_Type => Customer,
      Mappings => Customer_Mappings);

   package Invoice_Persistence is new Custom_Bean_Persistence
     (Bean_Type => Invoice,
      Mappings => Invoice_Mappings);

   DB_Descr : constant GNATCOLL.SQL.Exec.Database_Description
     := GNATCOLL.SQL.Postgres.Setup
       (Database => "mydb");

   overriding function Property_Names (From : Customer)
                                       return Meadowsweet.String_Array is
   begin
      return (To_Unbounded_String ("id"),
              To_Unbounded_String ("name"));
   end Property_Names;

   overriding function Get_Value (From : Customer;
                                  Name : String)
                                  return Util.Beans.Objects.Object is
   begin
      if Name = "id" then
         return To_Object (From.Id);
      end if;
      if Name = "name" then
         return To_Object (From.Name);
      end if;
      return Null_Object;
   end Get_Value;

   overriding procedure Set_Value (From : in out Customer;
                                   Name : String;
                                   Value : Util.Beans.Objects.Object) is
   begin
      if Name = "id" then
         From.Id := To_Integer (Value);
      elsif Name = "name" then
         From.Name := To_Unbounded_String (Value);
      else
         raise No_Value;
      end if;
   end Set_Value;

   procedure Get (Id : Positive;
                  Result : out Customer;
                  Found : out Boolean)
   is
      DB : constant Database_Connection
        := Tasking.Get_Task_Connection (DB_Descr);
   begin
      Customer_Persistence.Get_By_Key
        (DB, "customers", Id, Customer_From_Cursor'Access,
         Result, Found);
   end Get;

   function Get_All return Customer_Vectors.Vector is
      DB : constant Database_Connection
        := Tasking.Get_Task_Connection (DB_Descr);
      Result : Customer_Vectors.Vector;

      Objects : constant Customer_Persistence.Bean_Array
        := Customer_Persistence.Get_From_Table
          (DB,
           "customers",
           Customer_From_Cursor'Access,
           (1 => (To_Unbounded_String ("name"), Asc)));
   begin
      for I in Objects'Range loop
         Customer_Vectors.Append (Result, Objects (I));
      end loop;
      return Result;
   end Get_All;

   procedure Insert (C : Customer'Class) is
      DB : constant Database_Connection
        := Tasking.Get_Task_Connection (DB_Descr);
   begin
      Customer_Persistence.Insert (DB, "customers", C);
   end Insert;

   procedure Delete_Customer (Id : Positive) is
      DB : constant Database_Connection
        := Tasking.Get_Task_Connection (DB_Descr);
   begin
      Customer_Persistence.Delete (DB, "customers", Id);
   end Delete_Customer;

   overriding function Property_Names (From : Invoice)
                                       return Meadowsweet.String_Array is
   begin
      return (To_Unbounded_String ("id"),
              To_Unbounded_String ("recipient"),
              To_Unbounded_String ("items"));
   end Property_Names;

   overriding function Get_Value (From : Invoice;
                                  Name : String)
                                  return Object is
      Customer_Ptr : Customer_Access;
   begin
      if Name = "id" then
         return To_Object (From.Id);
      end if;
      if Name = "recipient" then
         Customer_Ptr := new Customer;
         Customer_Ptr.all := From.Recipient;
         return To_Object (Customer_Ptr, DYNAMIC);
      end if;
      if Name = "items" then
         --  Convert vector to array
         return Meadowsweet.Beans.To_Object (From.Items);
      end if;
      return Null_Object;
   end Get_Value;

   overriding function Get_Bean
     (From : in out Invoice;
      Name : String)
      return Util.Beans.Basic.Readonly_Bean_Access is
   begin
      if Name = "recipient" then
         return From.Recipient'Unchecked_Access;
      end if;
      if Name = "items" then
         return From.Items'Unchecked_Access;
      end if;
      return null;
   end Get_Bean;

   overriding procedure Set_Value (From : in out Invoice;
                                   Name : String;
                                   Value : Object) is
   begin
      if Name = "id" then
         From.Id := To_Integer (Value);
      elsif Name = "recipient" then
         From.Recipient := Customer_Access (To_Bean (Value)).all;
      elsif Name = "items" then
         raise No_Value with "setting items is not supported";
      else
         raise No_Value with "property " & Name & " does not exist";
      end if;
   end Set_Value;

   procedure Get (Id : Positive; Target : in out Invoice) is
      DB : constant Database_Connection
        := Tasking.Get_Task_Connection (DB_Descr);
      Objects : constant Invoice_Persistence.Bean_Array
        := Invoice_Persistence.Get
          (DB => DB,
           Root_Table => "invoices",
           Where => Get_Value ("id") = Parameter (DB, 1),
           Joins => (To_Unbounded_String ("recipient"),
                     To_Unbounded_String ("items")),
           Params => (1 => +Id));
   begin
      if Objects'Length = 0 then
         raise Persistence_Error with "No invoice found with ID " & Id'Image;
      end if;
      --  !! Add parameter to signal no object found
      Target := Objects (1);
   end Get;

   function Get_All return Invoice_Vectors.Vector is
      DB : constant Database_Connection
        := Tasking.Get_Task_Connection (DB_Descr);
      Result : Invoice_Vectors.Vector;
      Objects : constant Invoice_Persistence.Bean_Array
        := Invoice_Persistence.Get
          (DB => DB,
           Root_Table => "invoices",
           Distinct => True,
           Joins => (1 => To_Unbounded_String ("recipient")),
           Order => (1 => (Name => To_Unbounded_String ("id"),
                           Direction => Asc)));
   begin
      for I in Objects'Range loop
         Invoice_Vectors.Append (Result, Objects (I));
      end loop;
      return Result;
   end Get_All;

   procedure Insert (Source : Invoice'Class) is
      DB : constant Database_Connection
        := Tasking.Get_Task_Connection (DB_Descr);
   begin
      Invoice_Persistence.Insert (DB, "invoices", Source);
   end Insert;

   procedure Delete_Invoice (Id : Positive) is
      DB : constant Database_Connection
        := Tasking.Get_Task_Connection (DB_Descr);
   begin
      Invoice_Persistence.Delete (DB, "invoices", Id);
   end Delete_Invoice;

   procedure Insert (Source : Item'Class) is
      DB : constant Database_Connection
        := Tasking.Get_Task_Connection (DB_Descr);
   begin
      Insert (DB, "items", Invoice_Mappings, Source, "items");
   end Insert;

   procedure Delete_Item (Id : Positive) is
      DB : constant Database_Connection
        := Tasking.Get_Task_Connection (DB_Descr);
   begin
      Invoice_Persistence.Delete (DB, "items", Id);
   end Delete_Item;

   procedure Update (Source : Item'Class) is
      DB : constant Database_Connection
        := Tasking.Get_Task_Connection (DB_Descr);
   begin
      Update (DB, "items", Invoice_Mappings, Source, "items");
   end Update;

   overriding
   function Property_Names (From : Item)
                            return Meadowsweet.String_Array is
   begin
      return (To_Unbounded_String ("id"),
              To_Unbounded_String ("invoice_id"),
              To_Unbounded_String ("product"),
              To_Unbounded_String ("quantity"));
   end Property_Names;

   overriding
   function Get_Value (From : Item;
                       Name : String)
                       return Object is
   begin
      if Name = "id" then
         return To_Object (From.Id);
      end if;
      if Name = "invoice_id" then
         return To_Object (From.Invoice_Id);
      end if;
      if Name = "product" then
         return To_Object (From.Product);
      end if;
      if Name = "quantity" then
         return To_Object (From.Quantity);
      end if;
      return Null_Object;
   end Get_Value;

   overriding
   procedure Set_Value (From : in out Item;
                        Name : String;
                        Value : Object) is
   begin
      if Name = "id" then
         From.Id := To_Integer (Value);
      elsif Name = "invoice_id" then
         From.Invoice_Id := To_Integer (Value);
      elsif Name = "product" then
         From.Product := To_Unbounded_String (Value);
      elsif Name = "quantity" then
         From.Quantity := To_Integer (Value);
      else
         raise No_Value;
      end if;
   end Set_Value;

end Invoice_DB;
