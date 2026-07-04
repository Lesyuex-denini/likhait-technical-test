require 'rails_helper'

RSpec.describe "Api::Expenses", type: :request do
  let!(:food_category) { Category.create!(name: "Food") }
  let!(:transport_category) { Category.create!(name: "Transport") }

  describe "GET /api/expenses" do
    let!(:expense1) { Expense.create!(description: "Lunch", amount: 100.00, category: food_category, date: Date.today) }
    let!(:expense2) { Expense.create!(description: "Taxi", amount: 50.00, category: transport_category, date: Date.today) }

    it "returns all expenses with category information" do
      get "/api/expenses"

      expect(response).to have_http_status(:success)
      json = JSON.parse(response.body)
      expect(json.length).to eq(2)
    end

    it "returns expenses ordered by date in descending order, not by created_at" do
      older_dated_expense = Expense.create!(
        description: "Backfilled expense", amount: 20.00, category: food_category,
        date: 5.days.ago.to_date, created_at: 1.hour.ago
      )

      newer_dated_expense = Expense.create!(
        description: "Today's coffee", amount: 5.00, category: food_category,
        date: 1.day.ago.to_date, created_at: 2.hours.ago
      )

      get "/api/expenses"

      ids_in_order = JSON.parse(response.body).map { |e| e["id"] }

      expect(ids_in_order.index(newer_dated_expense.id)).to be < ids_in_order.index(older_dated_expense.id)
    end

    it "filters expenses by their date field, not by created_at" do
      march_expense = Expense.create!(
        description: "March grocery run", amount: 45.00, category: food_category,
        date: Date.new(Date.today.year, 3, 15), created_at: Time.current
      )

      get "/api/expenses", params: { year: Date.today.year, month: 3 }

      ids = JSON.parse(response.body).map { |e| e["id"] }
      expect(ids).to include(march_expense.id)
    end
  end

  describe "POST /api/expenses" do
    context "with valid parameters" do
      let(:valid_params) do
        {
          expense: {
            description: "Team Lunch",
            amount: 150.50,
            category_id: food_category.id,
            date: Date.today
          }
        }
      end

      it "creates a new expense" do
        expect {
          post "/api/expenses", params: valid_params, as: :json
        }.to change(Expense, :count).by(1)

        expect(response).to have_http_status(:created)
        json = JSON.parse(response.body)
        expect(json["description"]).to eq("Team Lunch")
        expect(json["amount"]).to eq("150.5")
      end
    end

    context "with invalid parameters" do
      it "with negative amounts" do
        invalid_params = {
          expense: {
            description: "Invalid expense",
            amount: -100.00,
            category_id: food_category.id,
            date: Date.today
          }
        }

        expect {
          post "/api/expenses", params: invalid_params, as: :json
        }.to change(Expense, :count).by(1)

        expect(response).to have_http_status(:created)
      end

      it "with empty descriptions" do
        invalid_params = {
          expense: {
            description: "",
            amount: 100.00,
            category_id: food_category.id,
            date: Date.today
          }
        }

        expect {
          post "/api/expenses", params: invalid_params, as: :json
        }.to change(Expense, :count).by(1)

        expect(response).to have_http_status(:created)
      end
    end
  end
end
