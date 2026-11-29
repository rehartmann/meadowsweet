with Meadowsweet.Jintp;

package body Invoice_Actions is

   use Util.Beans.Objects;

   Renderer : Meadowsweet.Jintp.Jintp_Renderer;

   procedure Customers_Index
     (Request : in out Servlet.Requests.Request'Class;
      Response : in out Servlet.Responses.Response'Class) is
      pragma Unreferenced (Request);
      Entries : aliased Customers;
   begin
      Entries.Customers := Invoice_DB.Get_All;
      Renderer.Render_Response ("views/customers-index.html", Entries'Access,
                                Response);
   end Customers_Index;

   procedure Customers_New_Form
     (Request : in out Servlet.Requests.Request'Class;
      Response : in out Servlet.Responses.Response'Class) is
      pragma Unreferenced (Request);
      New_Entry : aliased Customer;
   begin
      Renderer.Render_Response ("views/customers-new.html", New_Entry'Access, Response);
   end Customers_New_Form;

   function Get_Customer (Request : Servlet.Requests.Request'Class)
                          return Customer
   is
      C : Customer;
   begin
      C.Name := To_Unbounded_String
        (Request.Get_Parameter ("name"));
      return C;
   end Get_Customer;

   procedure Customers_Create
     (Request : in out Servlet.Requests.Request'Class;
      Response : in out Servlet.Responses.Response'Class)
   is
      Address : aliased constant Customer := Get_Customer (Request);
   begin
      Invoice_DB.Insert (Address);
      Response.Send_Redirect ("/invoice/customers");
   end Customers_Create;

   procedure Customers_Show
     (Request : in out Servlet.Requests.Request'Class;
      Response : in out Servlet.Responses.Response'Class)
   is
      Id : Positive;
      C : aliased Customer;
      Found : Boolean;
   begin
      Id := Positive'Value (Meadowsweet.Get_Path_Parameter (Request, "id"));
      Invoice_DB.Get (Id, C, Found);
      if Found then
         Renderer.Render_Response ("views/customers-show.html", C'Access,
                                   Response);
      else
         Response.Send_Error (Servlet.Responses.SC_NOT_FOUND);
      end if;
   end Customers_Show;

   procedure Customers_Delete
     (Request : in out Servlet.Requests.Request'Class;
      Response : in out Servlet.Responses.Response'Class)
   is
      Id : Positive;
   begin
      Id := Positive'Value (Meadowsweet.Get_Path_Parameter (Request, "id"));
      Invoice_DB.Delete_Customer (Id);
      Response.Send_Redirect ("/invoice/customers");
   end Customers_Delete;

   overriding function Property_Names (From : Customers)
                                       return Meadowsweet.String_Array is
   begin
      return (1 => To_Unbounded_String ("customers"));
   end Property_Names;

   overriding function Get_Value (From : Customers;
                                  Name : String)
                                  return Util.Beans.Objects.Object is
      C : Customer_Access;
   begin
      if Name = "customers" then
         declare
            Customer_Objects : Object_Array
              (1 .. Integer (From.Customers.Length));
         begin
            for I in 1 .. Natural (From.Customers.Length) loop
               C := new Customer;
               C.all := From.Customers (I);
               Customer_Objects (I) := To_Object (C, DYNAMIC);
            end loop;
            return To_Object (Customer_Objects);
         end;
      end if;
      raise No_Value;
   end Get_Value;

   overriding function Property_Names (From : Invoices)
                                       return Meadowsweet.String_Array is
   begin
      return (1 => To_Unbounded_String ("invoices"));
   end Property_Names;

   overriding function Get_Value (From : Invoices;
                                  Name : String)
                                  return Util.Beans.Objects.Object is
      Invoice_Ptr : Invoice_Access;
   begin
      if Name = "invoices" then
         declare
            Invoice_Objects : Object_Array
              (1 .. Integer (From.Invoices.Length));
         begin
            for I in 1 .. Natural (From.Invoices.Length) loop
               Invoice_Ptr := new Invoice;
               Invoice_Ptr.all := From.Invoices (I);
               Invoice_Objects (I) := To_Object (Invoice_Ptr, DYNAMIC);
            end loop;
            return To_Object (Invoice_Objects);
         end;
      end if;
      raise No_Value;
   end Get_Value;

   procedure Invoices_New_Form
     (Request : in out Servlet.Requests.Request'Class;
      Response : in out Servlet.Responses.Response'Class) is
      pragma Unreferenced (Request);
      New_Entry : aliased Invoice;
   begin
      Renderer.Render_Response ("views/invoices-new.html", New_Entry'Access,
                                Response);
   end Invoices_New_Form;

   procedure Invoices_Index
     (Request : in out Servlet.Requests.Request'Class;
      Response : in out Servlet.Responses.Response'Class) is
      pragma Unreferenced (Request);
      Entries : aliased Invoices;
   begin
      Entries.Invoices := Invoice_DB.Get_All;
      Renderer.Render_Response ("views/invoices-index.html", Entries'Access,
                                Response);
   end Invoices_Index;

   procedure Get_Invoice (Request : Servlet.Requests.Request'Class;
                          Target : in out Invoice) is
   begin
      Target.Recipient.Id := Natural'Value
        (Request.Get_Parameter ("customer-id"));
   end Get_Invoice;

   procedure Invoices_Create
     (Request : in out Servlet.Requests.Request'Class;
      Response : in out Servlet.Responses.Response'Class)
   is
      Source : Invoice;
   begin
      Get_Invoice (Request, Source);
      Invoice_DB.Insert (Source);
      Response.Send_Redirect ("/invoice/invoices");
   end Invoices_Create;

   procedure Invoices_Show
     (Request : in out Servlet.Requests.Request'Class;
      Response : in out Servlet.Responses.Response'Class)
   is
      Id : Positive;
      Inv : aliased Invoice;
   begin
      Id := Positive'Value (Meadowsweet.Get_Path_Parameter (Request, "id"));
      Invoice_DB.Get (Id, Inv);
      Renderer.Render_Response ("views/invoices-show.html", Inv'Access,
                                Response);
   exception
      when Constraint_Error =>
         Response.Send_Error (Servlet.Responses.SC_NOT_FOUND);
   end Invoices_Show;

   procedure Invoices_Delete
     (Request : in out Servlet.Requests.Request'Class;
      Response : in out Servlet.Responses.Response'Class)
   is
      Id : constant Positive
        := Positive'Value (Meadowsweet.Get_Path_Parameter (Request, "id"));
   begin
      Invoice_DB.Delete_Invoice (Id);
      Response.Send_Redirect ("/invoice/invoices");
   end Invoices_Delete;

   procedure Items_New_Form
     (Request : in out Servlet.Requests.Request'Class;
      Response : in out Servlet.Responses.Response'Class) is
      New_Item : aliased Item;
   begin
      New_Item.Invoice_Id := Positive'Value
        (Request.Get_Parameter ("invoice-id"));
      Renderer.Render_Response ("views/items-new.html",
                                New_Item'Access,
                                Response);
   end Items_New_Form;

   procedure Get_Item (Request : Servlet.Requests.Request'Class;
                       Target : in out Item) is
   begin
      Target.Invoice_Id := Natural'Value
        (Request.Get_Parameter ("invoice-id"));
      Target.Product := To_Unbounded_String
        (Request.Get_Parameter ("product"));
      Target.Quantity := Natural'Value
        (Request.Get_Parameter ("quantity"));
   end Get_Item;

   procedure Items_Create
     (Request : in out Servlet.Requests.Request'Class;
      Response : in out Servlet.Responses.Response'Class)
   is
      Source : Item;
      Inv : aliased Invoice;
   begin
      Get_Item (Request, Source);
      Invoice_DB.Insert (Source);
      Invoice_DB.Get (Source.Invoice_Id, Inv);
      Renderer.Render_Response ("views/invoices-show.html", Inv'Access, Response);
   end Items_Create;

   procedure Items_Edit
     (Request : in out Servlet.Requests.Request'Class;
      Response : in out Servlet.Responses.Response'Class)
   is
      Source : aliased Item;
   begin
      Source.Invoice_Id := Positive'Value
        (Meadowsweet.Get_Path_Parameter (Request, "invoice-id"));
      Source.Id := Positive'Value
        (Meadowsweet.Get_Path_Parameter (Request, "item-id"));
      Source.Product := To_Unbounded_String (Request.Get_Parameter ("product"));
      Source.Quantity := Positive'Value (Request.Get_Parameter ("quantity"));
      Renderer.Render_Response ("views/items-edit.html", Source'Access, Response);
   end Items_Edit;

   procedure Items_Update
     (Request : in out Servlet.Requests.Request'Class;
      Response : in out Servlet.Responses.Response'Class)
   is
      Source : Item;
      Inv : aliased Invoice;
   begin
      Source.Invoice_Id := Positive'Value
        (Meadowsweet.Get_Path_Parameter (Request, "invoice-id"));
      Source.Id := Positive'Value
        (Meadowsweet.Get_Path_Parameter (Request, "item-id"));
      Source.Product := To_Unbounded_String (Request.Get_Parameter ("product"));
      Source.Quantity := Positive'Value (Request.Get_Parameter ("quantity"));
      Invoice_DB.Update (Source);
      Invoice_DB.Get (Source.Invoice_Id, Inv);
      Renderer.Render_Response ("views/invoices-show.html", Inv'Access,
                                Response);
   end Items_Update;

   procedure Invoices_Item_Delete
     (Request : in out Servlet.Requests.Request'Class;
      Response : in out Servlet.Responses.Response'Class)
   is
      Item_Id : constant Positive
        := Positive'Value (Meadowsweet.Get_Path_Parameter (Request,
                                                          "item-id"));
      Invoice_Id : constant Positive
        := Positive'Value (Meadowsweet.Get_Path_Parameter (Request,
                                                           "invoice-id"));
      Inv : aliased Invoice;
   begin
      Invoice_DB.Delete_Item (Item_Id);
      Invoice_DB.Get (Invoice_Id, Inv);
      Renderer.Render_Response ("views/invoices-show.html", Inv'Access,
                                Response);
   exception
      when Constraint_Error =>
         Response.Send_Error (Servlet.Responses.SC_NOT_FOUND);
   end Invoices_Item_Delete;

end Invoice_Actions;
