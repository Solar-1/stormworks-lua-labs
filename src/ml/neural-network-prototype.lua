-- Neural Network Prototype
--
-- Single hidden-layer feedforward neural network trained at
-- startup to predict engine tuning corrections from sensor data.

gN = input.getNumber
sN = output.setNumber
pgN = property.getNumber

-- Network architecture

input_size = 3
hidden_size = pgN("Hidden Nodes")
output_size = 1
learning_rate = pgN("Learning Rate")

-- Initialize the network weights and biases randomly
W1 = {}
for i = 1, input_size do
    W1[i] = {}
    for j = 1, hidden_size do
        W1[i][j] = math.random()
    end
end
b1 = {}
for i = 1, hidden_size do
    b1[i] = math.random()
end
W2 = {}
for i = 1, hidden_size do
    W2[i] = {}
    for j = 1, output_size do
        W2[i][j] = math.random()
    end
end
b2 = {}
for i = 1, output_size do
    b2[i] = math.random()
end

-- Define the activation function (sigmoid)
function sigmoid(x)
    return 1 / (1 + math.exp(-x))
end

-- Define the derivative of the activation function (sigmoid)
function sigmoid_prime(x)
    return sigmoid(x) * (1 - sigmoid(x))
end

-- Define the forward pass function
function forward(x)
    hidden = {}
    for i = 1, hidden_size do
        h = 0
        for j = 1, input_size do
            h = h + x[j] * W1[j][i]
        end
        h = h + b1[i]
        hidden[i] = sigmoid(h)
    end
    output = 0
    for i = 1, hidden_size do
        output = output + hidden[i] * W2[i][1]
    end
    output = output + b2[1]
    return sigmoid(output), hidden
end

-- Define the backward pass function
function backward(x, y, output, hidden)
    delta_output = (output - y) * sigmoid_prime(output)
    delta_hidden = {}
    for i = 1, hidden_size do
        delta_hidden[i] = delta_output * W2[i][1] * sigmoid_prime(hidden[i])
    end
    for i = 1, hidden_size do
        for j = 1, output_size do
            W2[i][j] = W2[i][j] - learning_rate * delta_output * hidden[i]
        end
    end
    for i = 1, input_size do
        for j = 1, hidden_size do
            W1[i][j] = W1[i][j] - learning_rate * delta_hidden[j] * x[i]
        end
    end
    for i = 1, hidden_size do
        b1[i] = b1[i] - learning_rate * delta_hidden[i]
    end
    b2[1] = b2[1] - learning_rate * delta_output
end

-- Define the train function
function train(data, num_epochs)
    for epoch = 1, num_epochs do
        total_loss = 0
        for i = 1, #data do
            x = data[i][1]
            y = data[i][2]
            output, hidden = forward(x)
            loss = (output - y)^2
            total_loss = total_loss + loss
            backward(x, y, output, hidden)
        end
    end
end

function test(data, model)
    -- Compute the network's predictions for the test data
    for i = 1, #data do
        x = data[i][1]
        y = data[i][2]
        hidden = {}
        for j = 1, input_size do
            h = 0
            for k = 1, input_size do
                h = h + x[k] * model.W1[k][j]
            end
            h = h + model.b1[j]
            hidden[j] = sigmoid(h)
        end
        output = 0
        for j = 1, hidden_size do
            output = output + hidden[j] * model.W2[j][1]
        end
        output = output + model.b2[1]
        prediction = sigmoid(output)
    end
end

array = {}
function movingAverage(data,values)
	table.insert(array,data)
	if #array > values then
		table.remove(array,1)
	end
	sum = 0
	for k,v in ipairs(array) do
		sum = sum + v
	end	
	return sum / #array
end


train_data = {
  { {0,0,0}, 0 },
  { {0.31,0.17,0}, 0.08 },
  { {0.4,0.22,0}, 0.11 },
  { {0.49,0.27,0}, 0.14 },
  { {0.59,0.32,0}, 0.19 },
  { {0.7,0.38,0}, 0.25 },
  { {0.81,0.44,0}, 0.31 },
  { {0.31,0.17,1}, 0.08 },
  { {0.4,0.22,1}, -0.19 },
  { {0.49,0.27,1}, -0.05 },
  { {0.59,0.32,1}, 0.02 },
  { {0.7,0.38,1}, 0.09 },
  { {0.82,0.44,1}, 0.17 }
}

train(train_data, pgN("Training Loops"))
function onTick()
	
	airM = gN(1)
	fuelM = gN(2)
	temp = gN(3)
	plateau = temp > 80 and 1 or 0
	
	test_data = {
  { {airM, fuelM, plateau}}
}
	
for i = 1, #test_data do
    x = test_data[i][1]
    output, _ = forward(x)
    sN(1,movingAverage(output,60))
	end
end
	